import Foundation
import WebKit

/// Native-side knobs that depend on how Google / YouTube behave today.
/// Page-side knobs (config keys, endpoints, player API names) live in
/// Resources/player.js.
enum Tuning {
    /// Tracks whose playlists are remembered for Add to Playlist's checkmarks.
    static let holdingCacheSize = 200
    /// The player page usually starts in one to three seconds. After the
    /// first of these the Welcome screen says it is taking long; after the
    /// second it offers to start again.
    static let startSlowSeconds: Double = 6
    static let startRetrySeconds: Double = 15
    /// The track's name in the menu bar is cut after this many characters:
    /// the menu bar is short of room, more so beside a notch.
    /// How long a Bluetooth device asked for in Sound Output may take to
    /// connect and still get the sound.
    static let bluetoothConnectSeconds: Double = 20
    static let menuBarTrackLength = 32
    /// The list of playlists is not asked for again sooner than this when
    /// the Playlists page comes into view.
    static let playlistsFreshSeconds: Double = 30
    /// Waiting for data this long is said on the screen; shorter waits, as
    /// at the start of every track, are not.
    static let bufferingNoticeSeconds: Double = 1.5
    /// A Play that has brought nothing after this long (past the notice)
    /// is given up, with a word in the strip; the track stays.
    static let loadTimeoutSeconds: Double = 30
    /// The widget is redrawn this long after the last change, so a burst of
    /// reports is one redraw.
    static let widgetDelay: Double = 1.0
    /// How often the app writes its heartbeat and its list of processes.
    static let heartbeatSeconds: TimeInterval = 60
    /// The first list of processes, once WebKit's helpers are running.
    static let firstProcessListWait: TimeInterval = 10
    /// The artwork sent to the widget, square, in pixels.
    static let widgetArtworkPixels = 320
    static let widgetArtworkQuality: Double = 0.85
    /// A playlist made here is shown at once and the library is asked again
    /// this often until it lists it, for this long at most.
    static let newPlaylistRetrySeconds: Double = 15
    static let newPlaylistWaitSeconds: Double = 300
    /// How long the vibe maker waits for a sleeping player page to load.
    // The dithered cover (DESIGN.md, One screen, The cover).
    /// The picture is this many dots a side, whatever its size on screen.
    static let coverDots = 164
    static let coverContrast: Float = 1.25
    static let coverFrameSeconds: Double = 1.0 / 30
    /// It breathes: lighter and darker by this much (of 255), this slowly.
    static let coverBreath: Float = 6
    /// A cover stands still when a breath would move more than this share of its dots.
    static let coverRestlessLimit: Float = 0.28
    /// The little more light that share is measured with: about a third of a second of a breath.
    static let coverRestlessStep: Float = 1
    static let coverBreathSeconds: Double = 16.3
    /// Now and then a band of rows slides aside by a dot or two and back.
    static let coverBandEverySeconds: Double = 5.5
    static let coverBandSeconds: Double = 1.6
    static let coverBandRows = 10...32
    static let coverBandShift: Float = 2.5
    /// A new cover comes out of the dark in this time.
    static let coverRevealSeconds: Double = 0.7
    /// On a beat, when B-Side can hear one (not built yet): the lift of an
    /// ordinary and of every fourth beat, and how fast it rises and fades.
    static let coverBeatLift: Float = 11
    static let coverStrongBeatLift: Float = 20
    static let coverBeatAttack: Double = 9
    static let coverBeatDecay: Double = 2.6

    // Listening memory and the guess made from it.
    /// The page reports every few seconds; a longer gap is not listening.
    static let playReportGapSeconds: Double = 15
    /// A track this close to its end when the next starts played out.
    static let playedOutSlackSeconds: Double = 10
    /// Listens taken from the old event log: shorter are mostly test runs,
    /// longer a Mac left asleep.
    static let importedPlaySeconds: ClosedRange<Double> = 30...900
    /// Before this the log holds only the first spike's test runs (1 October 2026, UTC).
    static let importedSince = Date(timeIntervalSince1970: 1_790_812_800)
    /// The track the early test runs started with.
    static let testTrackID = "dQw4w9WgXcQ"
    /// Fewer listens than this at such an hour, and the guess looks wider.
    static let guessEnoughListens = 20
    static let guessHalfLifeDays: Double = 30
    static let guessArtists = 8
    /// Of them, how many are searched when the guess is played: each takes a moment.
    static let guessArtistsSearched = 5
    /// The songs found for a guess are searched again after this long.
    static let guessPreparedHours: Double = 24
    /// Paused longer than this, Play starts what fits the hour now, not the old track.
    static let sameTrackMinutes: Double = 30
    /// While nothing plays, the guess is looked at again this often, window or no window.
    static let guessCheckSeconds: Double = 300
    // The field of the one-screen look.
    /// Own playlists listed while nothing is typed, and found by name.
    static let fieldOwnShown = 7
    static let fieldOwnFound = 3
    /// Rows from YouTube Music's search.
    static let fieldFound = 6
    /// The typing rests this long before a search goes out.
    static let fieldRestSeconds = 0.35
    /// The field takes words for a mood, not a name, when there are this
    /// many of them, or one of these is among them.
    static let fieldMoodWords = 5
    static let fieldMoodCues: Set<String> = [
        "music", "songs", "mood", "vibe", "something",
        "музыка", "музыку", "музыки", "песни", "для", "под", "вайб", "настроение", "нибудь",
    ]
    /// Rows of Up next in the one-screen look.
    static let queueShown = 20
    /// What the sleep timer's row steps through, in minutes; then off.
    static let sleepMinutes = [15, 30, 60]
    /// This many tracks passed over in a row, and the guess turns to other artists.
    static let skipsToTurn = 2
    /// Next within this many seconds says "not this".
    static let passedOverSeconds: Double = 30
    static let passedOverPenaltyMinutes: Double = 1
    static let likedWeight: Double = 1.5
    static let pageWaitSeconds: Double = 20
    /// Google sign-in tends to reject embedded web views ("This browser or app
    /// may not be secure"). Presenting as Safari avoids that. Set to nil to use
    /// WKWebView's default user agent.
    static let userAgent: String? =
        "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.0 Safari/605.1.15"

    static let musicHome = URL(string: "https://music.youtube.com/")!
    /// A track's link, before its video ID: what Copy Link copies.
    static let trackLink = "https://music.youtube.com/watch?v="

    /// Google's own sign-out, back to YouTube Music; Google's device mark
    /// stays, as in a browser.
    static let signOut = URL(string:
        "https://accounts.google.com/Logout?continue=https%3A%2F%2Fmusic.youtube.com%2F")!
    /// How long sign-out waits for Google's page before removing the
    /// cookies anyway.
    static let signOutSeconds: Double = 8
    /// Google's cookies that carry the sign-in (observed, not documented).
    /// The rest (NID, the account chooser, the device's marks) stay.
    static let googleSessionCookies: Set<String> = ["SID", "HSID", "SSID", "APISID", "SAPISID", "LSID", "OSID",
                                                    "SIDCC", "LOGIN_INFO"]
    static let googleSessionCookiePrefixes = ["__Secure-1PSID", "__Secure-3PSID", "__Secure-1PAPISID",
                                              "__Secure-3PAPISID", "__Host-1PLSID", "__Host-3PLSID",
                                              "__Secure-OSID", "__Secure-1PSIDCC", "__Secure-3PSIDCC"]
    /// The menu bar icon's size, in points: as tall as the system's own.
    static let menuBarIconPoints: CGFloat = 15
    static let signIn = URL(string:
        "https://accounts.google.com/ServiceLogin?service=youtube&continue=https%3A%2F%2Fmusic.youtube.com%2F")!

    /// The playlist ID of "Liked Music", the same for every account.
    static let likedMusicID = "LM"

    /// The player page: an empty document that is given YouTube Music's origin.
    static let emptyPage = "<!doctype html><html><head><meta charset=\"utf-8\"><title>B-Side</title></head><body></body></html>"

    /// How WebKit schedules a web view that is not on screen. `.none` keeps it
    /// running at full speed; try `.throttle` to see if playback survives it.
    static let inactiveScheduling: WKPreferences.InactiveSchedulingPolicy = .none

    /// Lets Safari's Web Inspector attach (Develop menu). Do not attach during a
    /// measurement run: the inspector itself costs memory.
    static let inspectable = true

    /// The `variant` column in measurement CSVs and the event log. The spike
    /// compared variants A to D; D is the one that was kept (see RESULTS.md).
    static let measurementLabel = "D"

    /// How long a track notification waits for its artwork before it goes
    /// without one.
    static let notificationArtworkWait: TimeInterval = 3

    /// How long a timed-lyrics source may take before the next one is tried.
    static let lyricsWait: TimeInterval = 5
    /// LRCLIB's lyrics count only for a recording this close in length, in
    /// seconds; a longer video or another edit would drift out of time.
    static let lyricsLengthTolerance: Double = 2

    /// A failed artwork download is tried once more after this many seconds.
    static let artworkRetryDelay: TimeInterval = 1
    /// Small artwork (Thumbnails): tries per download, how long a picture
    /// that failed every try is left alone before it is asked for again,
    /// and the memory the decoded pictures may take, about a thousand rows.
    static let thumbnailAttempts = 3
    static let thumbnailRetryAfter: TimeInterval = 20
    static let thumbnailCacheBytes = 64 * 1024 * 1024
    /// The pictures as they came (JPEG), kept by the URL cache: in memory,
    /// and on disk across launches.
    static let pictureMemoryCacheBytes = 16 * 1024 * 1024
    static let pictureDiskCacheBytes = 150 * 1024 * 1024
    /// How far VoiceOver's adjust gestures move the progress bar, in seconds.
    static let seekStep: TimeInterval = 10
    /// The playback clock (PlaybackClock): a report off by less than the
    /// tolerance is eased in over `clockEase` seconds; the shown time is
    /// redrawn just after each new second.
    static let clockTolerance: TimeInterval = 1.5
    static let clockEase: TimeInterval = 3
    static let clockMinimumTick: TimeInterval = 0.05
    static let clockMargin: TimeInterval = 0.02
    /// Artist and album pages kept for going back to them.
    static let explorePagesKept = 30
    /// How long a notice such as "Added to …" stays.
    static let noticeTime: TimeInterval = 2.5
}

/// A video, a playlist, or a video within a playlist.
struct PlayTarget: Equatable {
    var videoID: String?
    var listID: String?
    /// Ask the server for the playlist in random order.
    var shuffle = false
    /// Start the playlist at this track (0-based).
    var startIndex = 0
    /// A track without a list goes on with this track's radio instead of
    /// its own: the radio a vibe started, resumed at a later track of it.
    var radioOf: String?

    init(videoID: String?, listID: String?, shuffle: Bool = false, startIndex: Int = 0) {
        self.videoID = videoID
        self.listID = listID
        self.shuffle = shuffle
        self.startIndex = startIndex
    }

    /// Accepts a bare video ID (11 characters), a bare playlist ID, or a full
    /// YouTube / YouTube Music URL.
    init?(_ input: String) {
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }
        if let components = URLComponents(string: text), components.host != nil {
            videoID = components.queryItems?.first { $0.name == "v" }?.value
            listID = components.queryItems?.first { $0.name == "list" }?.value
            if videoID == nil && listID == nil { return nil }
        } else if text.count == 11 {
            videoID = text
        } else {
            listID = text
        }
    }
}
