import Foundation

/// A guess already turned into songs, kept between launches: Play then
/// needs no search. It is made again when the hour or the listening moves
/// the guess, and once it is old.
struct PreparedGuess: Codable, Equatable {
    struct Song: Codable, Equatable {
        var videoID: String
        var title: String
        var artist: String
        /// The cover, so the song can be shown before the page knows it.
        var artwork: String?
    }

    var part: String
    var weekend: Bool
    /// The artists that were searched, to see when the guess has moved.
    var artists: [String]
    var songs: [Song]
    var made: Date

    /// A test run leaves the real one alone.
    static let file = Settings.isScratch
        ? FileManager.default.temporaryDirectory.appendingPathComponent("b-side-scratch-guess.json")
        : ProcessReporter.directory.appendingPathComponent("guess.json")

    static func searched(of guess: Guess) -> [String] {
        Array(guess.artists.prefix(Tuning.guessArtistsSearched))
    }

    func fits(_ guess: Guess) -> Bool {
        part == guess.part.rawValue && weekend == guess.weekend && artists == Self.searched(of: guess) && !songs.isEmpty
    }

    func isFresh(at date: Date = Date()) -> Bool {
        date.timeIntervalSince(made) < Tuning.guessPreparedHours * 3600
    }

    static func load() -> PreparedGuess? {
        guard let data = try? Data(contentsOf: file) else { return nil }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try? decoder.decode(PreparedGuess.self, from: data)
    }

    func save() {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(self) else { return }
        try? data.write(to: Self.file, options: .atomic)
    }
}
