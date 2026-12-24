import AppKit

enum Keys {
    static let nativeNowPlaying = "nativeNowPlaying"
    static let reloadWhenPaused = "reloadWhenPaused"
    static let reloadAfterMinutes = "reloadAfterMinutes"
    static let forceAudioOnly = "forceAudioOnly"
    static let volume = "volume"                 // 0 to 100
    static let moods = "moods"                   // the Vibe tiles, JSON
    static let wasSignedIn = "wasSignedIn"       // greet with "Welcome back" while the player loads
    static let guest = "guest"                   // chose to use B-Side without signing in
    static let notifyTrack = "notifyTrack"       // a notification when the next track starts
    static let menuBarTrack = "menuBarTrack"     // the track's name next to the record in the menu bar
    static let playOnOpen = "playOnOpen"         // one screen: opening B-Side yourself starts the music
    static let oneScreen = "oneScreen"           // the one-screen look (docs/plans/one-screen.md); off brings the old pages back
    static let bluetoothOutputs = "bluetoothOutputs" // asked to see paired Bluetooth devices in Sound Output
    static let playlistOrder = "playlistOrder"   // the user's order of the playlists, by ID
    static let theme = "theme"                   // ThemeMode: system, light or dark
    static let uiSize = "uiSize"                 // "compact" or "large" (before 0.2; see uiScale)
    static let uiScale = "uiScale"               // what Theme multiplies sizes by: UISize.scale
    static let repeatMode = "repeatMode"         // RepeatMode: off, all or one
    static let vibeServer = "vibeServer"         // read vibe words on the B-Side server (off by default)
    static let vibeServerAddress = "vibeServerAddress" // that server's address
    static let vibeInstallID = "vibeInstallID"   // a random ID the server counts this Mac's vibes by
    // Launch arguments only, e.g. `open B-Side.app --args -play <id> -muted YES`
    static let play = "play"
    static let vibe = "vibe"                     // start Vibe (Liked Music, shuffled) at launch
    static let startHidden = "startHidden"       // start in the menu bar without the window, as at login
    static let muted = "muted"
    static let startIndex = "startIndex"         // start a playlist at this track (0-based)
    static let listTracks = "listTracks"         // debug: open this playlist's track list at launch
    static let playTrack = "playTrack"           // debug: with listTracks, play from this track (0-based)
    static let url = "url"                       // debug: load this URL instead of the player page
    static let page = "page"                     // debug: open the window on this page (nowPlaying, vibe, playlists, explore)
    static let makeVibe = "makeVibe"             // debug: make a vibe from these words once the page is ready, and log it
    static let vibeServerDebug = "vibeServerURL" // debug: -vibeServerURL <url> turns the server on with that address
    static let lastSession = "lastSession"       // the track that played last, shown paused at the next launch
    static let resume = "resume"                 // debug: press Play on the restored track once the app has started
    static let snapshotOnly = "snapshotOnly"     // with snapshot: only the pages whose name has this in it
    static let snapshot = "snapshot"             // render the screens with sample data into this folder and quit
    static let proxy = "proxy"                   // debug: host:port of an HTTP CONNECT proxy for all traffic
    static let captureTo = "captureTo"           // debug: write pictures of the real window into this folder…
    static let captureAt = "captureAt"           // …at these seconds after launch, "5,20,60"
    static let captureSize = "captureSize"       // debug: the window's size before the pictures, "500x700"
    static let scratch = "scratch"               // debug: settings and the last session in a throwaway domain
    static let signIn = "signIn"                 // debug: open the sign-in panel once the page is ready
    static let signOutTest = "signOutTest"       // debug, with freshStart only: sign out once the page is ready
    static let airPlayTest = "airPlayTest"       // debug: open the list of AirPlay speakers this many seconds after the page is ready, and log the windows
    static let memoryTest = "memoryTest"         // debug, scratch runs only: a made-up hour of listening through the memory, logged
    static let playGuess = "playGuess"           // debug: play what the listening memory says fits now, once the page is ready
    static let keepScratch = "keepScratch"       // debug: a scratch run starts from what the last one left (its last session), not from nothing
    static let skipTwice = "skipTwice"           // debug, with pressPlay: Next twice, a few seconds apart, after Play
    static let tuneTest = "tuneTest"             // debug: play what fits now leaned as Tune would, "energy,new,no words", each 0 (low end), 1 or 2 (high end)
    static let pressPlay = "pressPlay"           // debug: press the launch screen's Play this many seconds after the page is ready
    static let guessTest = "guessTest"           // debug: log what the listening memory would put on, for each part of a weekday and a weekend day
    static let browseTest = "browseTest"         // debug: browse these pages (IDs, comma-separated) once the page is ready, and log what they hold
    static let searchTest = "searchTest"         // debug: search these words, all kinds, once the page is ready, and log it
    static let wordsTest = "wordsTest"           // debug: play music for these words, as the field's mood row does, once the page is ready
    static let freshStart = "freshStart"         // debug: a first launch: scratch settings and a web store with no cookies
    static let updateFeed = "updateFeed"         // debug: read this appcast once at launch, show nothing, and log what it offers
}

enum Settings {
    /// Rendering design snapshots: a second copy of B-Side, next to the
    /// user's own, that must not touch the player, the menu bar or the
    /// user's settings.
    static let isSnapshot = UserDefaults.standard.string(forKey: Keys.snapshot) != nil
    /// A test run: it must not touch the user's settings or their last session.
    static let isScratch = isSnapshot || isFreshStart || UserDefaults.standard.bool(forKey: Keys.scratch)
    /// A first launch, for trying it again and again: nothing signed in,
    /// nothing remembered; the user's own sign-in is not touched.
    static let isFreshStart = UserDefaults.standard.bool(forKey: Keys.freshStart)
    /// The sample data a snapshot sets (volume, Vibe tiles) goes to a scratch
    /// domain, emptied before and after, instead of the user's settings.
    static let defaults: UserDefaults = isScratch ? scratch : .standard

    private static let scratchName = "\(Bundle.main.bundleIdentifier ?? "B-Side").snapshot"
    private static let scratch: UserDefaults = {
        let scratch = UserDefaults(suiteName: scratchName) ?? .standard
        // `-keepScratch YES`: the test run before this one left a session to come back to.
        if !UserDefaults.standard.bool(forKey: Keys.keepScratch) { scratch.removePersistentDomain(forName: scratchName) }
        return scratch
    }()

    static func clearScratch() {
        guard isSnapshot else { return }
        defaults.removePersistentDomain(forName: scratchName)
    }

    static func register() {
        defaults.register(defaults: [
            Keys.nativeNowPlaying: true,
            Keys.oneScreen: true,
            Keys.reloadWhenPaused: false,
            Keys.reloadAfterMinutes: 5,
            Keys.forceAudioOnly: true,
            Keys.volume: 100.0,
            Keys.notifyTrack: false,
            Keys.menuBarTrack: false,
            Keys.bluetoothOutputs: false,
        ])
    }

    static func bool(_ key: String) -> Bool { defaults.bool(forKey: key) }
}

/// Settings, Appearance: light, dark, or as the system is.
enum ThemeMode: String, CaseIterable, Identifiable {
    case system, light, dark

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: return "Automatic"
        case .light: return "Light"
        case .dark: return "Dark"
        }
    }

    static var current: ThemeMode {
        ThemeMode(rawValue: Settings.defaults.string(forKey: Keys.theme) ?? "") ?? .system
    }

    /// For the whole app: the windows, the menu and Settings. The colours
    /// in the asset catalog follow it.
    static func apply(_ mode: ThemeMode = current) {
        NSApp.appearance = switch mode {
        case .system: nil
        case .light: NSAppearance(named: .aqua)
        case .dark: NSAppearance(named: .darkAqua)
        }
    }
}

/// Settings, Appearance: the size of the text and the controls in the
/// window and the menu. Medium and Large are for reading at a distance or
/// with low vision. The window itself is dragged to any size.
enum UISize: String, CaseIterable, Identifiable {
    case small, medium, large

    var id: String { rawValue }
    var title: String { rawValue.capitalized }
    /// What Theme multiplies type, spacing and sizes by.
    var scale: CGFloat {
        switch self {
        case .small: return 1
        case .medium: return 1.15
        case .large: return 1.3
        }
    }

    /// The size whose scale this is, or the nearest.
    static func nearest(_ scale: CGFloat) -> UISize {
        allCases.min { abs($0.scale - scale) < abs($1.scale - scale) } ?? .small
    }

    /// The scale kept in the defaults, or the Compact / Large setting
    /// from before 0.2, which kept a name.
    static var currentScale: CGFloat {
        let kept = Settings.defaults.double(forKey: Keys.uiScale)
        if kept > 0 { return nearest(kept).scale }
        return Settings.defaults.string(forKey: Keys.uiSize) == "large" ? UISize.large.scale : UISize.small.scale
    }
}

/// Repeat, as in YouTube Music: off, the whole queue, or the current track.
enum RepeatMode: String, CaseIterable, Identifiable {
    case off, all, one

    var id: String { rawValue }

    var title: String {
        switch self {
        case .off: return "Off"
        case .all: return "All"
        case .one: return "One"
        }
    }

    var symbol: String { self == .one ? "repeat.1" : "repeat" }

    /// The order a click on the Repeat button goes through.
    var next: RepeatMode {
        switch self {
        case .off: return .all
        case .all: return .one
        case .one: return .off
        }
    }
}
