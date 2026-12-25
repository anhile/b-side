import Foundation

/// One listen of one track.
struct Play: Codable, Equatable {
    var started: Date
    var videoID: String
    var title: String
    var artist: String
    var artistID = ""
    /// Seconds it really sounded: pauses, buffering and ads left out.
    var seconds: Double = 0
    var duration: Double = 0
    /// "end" (played out), "next" (the listener pressed Next), or "other"
    /// (something else was started, or B-Side quit).
    var end = "other"
    var liked = false
    /// What it played from, by name: a vibe, a playlist, "" when unknown.
    var from = ""
    /// Worked out from the old event log, which kept only when a track
    /// started; its seconds are a guess.
    var estimated: Bool?
}

/// What was listened to and when, so B-Side can tell what fits the hour.
/// Kept on this Mac only, one JSON line per listen, in
/// Application Support/B-Side/plays.jsonl. YouTube Music's own history
/// cannot be used for this: it is empty for plays from B-Side.
@MainActor
final class ListeningMemory {
    static let shared = ListeningMemory()

    /// A test run leaves the real memory alone.
    static let file = Settings.isScratch
        ? FileManager.default.temporaryDirectory.appendingPathComponent("b-side-scratch-plays.jsonl")
        : ProcessReporter.directory.appendingPathComponent("plays.jsonl")

    private var current: Play?
    private var counting = false
    private var lastTick = Date()
    private var skipAsked = false

    private static let encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }()
    private static let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }()

    /// With every report of the page: counts the seconds, and closes a
    /// listen when another track has started.
    func update(_ state: PlayerState, from source: String, at now: Date = Date()) {
        if counting, current != nil {
            // A report comes every few seconds; a longer gap is the Mac asleep.
            current?.seconds += min(now.timeIntervalSince(lastTick), Tuning.playReportGapSeconds)
        }
        lastTick = now
        if let play = current, play.videoID != state.videoID, !state.isAd {
            close(skipAsked ? "next" : nil)
        }
        if current == nil, !state.videoID.isEmpty, !state.isAd {
            current = Play(started: now, videoID: state.videoID, title: state.title, artist: state.artist)
            skipAsked = false
        }
        if current?.videoID == state.videoID, !state.isAd {
            // The title and the rest arrive a moment after the ID.
            if !state.title.isEmpty { current?.title = state.title; current?.artist = state.artist }
            if !state.artistID.isEmpty { current?.artistID = state.artistID }
            if state.duration > 0 { current?.duration = state.duration }
            if !source.isEmpty { current?.from = source }
            current?.liked = state.isLiked
        }
        counting = state.isPlaying && !state.isBuffering && !state.isAd && current != nil
    }

    /// The listener pressed Next: the track that plays was passed over.
    func nextAsked() { skipAsked = true }

    /// Ends the listen that is open; with no reason given, by how far it got.
    func close(_ reason: String? = nil) {
        guard var play = current else { return }
        current = nil
        counting = false
        skipAsked = false
        play.end = reason ?? (play.duration > 0 && play.seconds >= play.duration - Tuning.playedOutSlackSeconds ? "end" : "other")
        guard play.seconds >= 1, !play.title.isEmpty else { return }
        Self.append([play])
        EventLog.write("play\t\(play.videoID)\t\(Int(play.seconds)) of \(Int(play.duration)) s, \(play.end)")
    }

    static func all() -> [Play] {
        guard let text = try? String(contentsOf: file, encoding: .utf8) else { return [] }
        return text.split(separator: "\n").compactMap { try? decoder.decode(Play.self, from: Data($0.utf8)) }
    }

    private static func append(_ plays: [Play]) {
        let lines = plays.compactMap { try? encoder.encode($0) }.map { $0 + Data("\n".utf8) }
        let data = lines.reduce(Data(), +)
        if let handle = try? FileHandle(forWritingTo: file) {
            defer { try? handle.close() }
            _ = try? handle.seekToEnd()
            try? handle.write(contentsOf: data)
        } else {
            try? data.write(to: file)
        }
    }

    /// Debug (`-memoryTest YES`, scratch runs only): a made-up hour of
    /// listening through a memory of its own; the event log shows what
    /// was kept. Expected: A 205 s end, B 15 s next, C 65 s other, D 20 s
    /// other (a track sounds until the report that shows the next one).
    static func selfTest() {
        guard Settings.isScratch else { return }
        let memory = ListeningMemory()
        var now = Date(timeIntervalSince1970: 1_800_000_000)
        func report(_ id: String, playing: Bool = true, ad: Bool = false, buffering: Bool = false, after seconds: Double = 5) {
            now += seconds
            var state = PlayerState()
            state.videoID = id
            state.title = "Track \(id)"
            state.artist = "Artist \(id)"
            state.duration = 200
            state.isPlaying = playing
            state.isAd = ad
            state.isBuffering = buffering
            memory.update(state, from: "Test", at: now)
        }
        for _ in 0...40 { report("A") }            // 200 s, then B starts by itself
        for _ in 0...2 { report("B") }             // 10 s, then Next
        memory.nextAsked()
        for _ in 0...4 { report("C") }             // 20 s
        for _ in 0..<12 { report("C", playing: false) } // paused for a minute
        for _ in 0...4 { report("C") }             // 20 s more
        for _ in 0..<6 { report("C", ad: true) }   // an ad
        report("C", buffering: true)               // and a wait for data
        for _ in 0...2 { report("C") }             // 10 s
        for _ in 0...1 { report("D") }             // C closes as "other"; D 5 s
        report("D", after: 300)                    // the Mac slept: 15 s, not 300
        memory.close()
    }

    // MARK: - The old event log

    /// Once, when there is no memory yet: the event log has when every
    /// track started since September 2026. How long each sounded is worked
    /// out from the next event, so only listens of half a minute to a
    /// quarter of an hour are taken; shorter ones are mostly test runs.
    static func importEventLog(from log: URL = EventLog.file) {
        guard !FileManager.default.fileExists(atPath: file.path),
              let text = try? String(contentsOf: log, encoding: .utf8) else { return }
        let stamp = ISO8601DateFormatter()
        var plays: [Play] = []
        var open: Play?
        var since = Date.distantPast
        var sounding = false
        // A run that began with the test track played its radio: not listening.
        var testRun = false
        func close(at time: Date) {
            guard var play = open else { return }
            open = nil
            if sounding { play.seconds += time.timeIntervalSince(since) }
            if Tuning.importedPlaySeconds.contains(play.seconds), !testRun, play.started >= Tuning.importedSince { plays.append(play) }
        }
        for line in text.split(separator: "\n") {
            let parts = line.split(separator: "\t", omittingEmptySubsequences: false)
            guard parts.count >= 3, let time = stamp.date(from: String(parts[0])) else { continue }
            switch parts[2] {
            case "track" where parts.count >= 5:
                close(at: time)
                let name = parts[4].components(separatedBy: " - ")
                open = Play(started: time, videoID: String(parts[3]), title: name.dropFirst().joined(separator: " - "),
                            artist: name[0], estimated: true)
                since = time
                sounding = true
            case "paused" where sounding:
                open?.seconds += time.timeIntervalSince(since)
                sounding = false
            case "playing" where open != nil && !sounding:
                since = time
                sounding = true
            case "load" where parts.count >= 4 && parts[3] == Tuning.testTrackID:
                close(at: time)
                testRun = true
            case "quit", "launch":
                close(at: time)
                testRun = false
            default:
                break
            }
        }
        append(plays)
        EventLog.write("memory\t\(plays.count) listens taken from the event log")
    }
}
