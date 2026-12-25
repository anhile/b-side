import AppKit
import SwiftUI
import WidgetKit

/// Renders every page in its main states to PNG files, light and dark, for
/// design review without a screen recording. Run with
/// `open B-Side.app --args -snapshot /path/to/folder`; the files land there
/// and the app quits. The window is the real one: same size, hidden title
/// bar, same views, only the player is a fixture.
@MainActor
enum Snapshots {
    /// One made-up band and its neighbours (SnapshotCovers): Night Drive by
    /// The Low Hours, from After Midnight, plays on every page.
    private static var artwork: URL? { SnapshotCovers.afterMidnight }
    private static var track: PlayerState { PlayerState(
        title: "Night Drive", artist: "The Low Hours", artworkURL: artwork, videoID: "x",
        position: 4, duration: 175, isPlaying: true, isAd: false, queueIndex: 3, queueCount: 50, queueHasMore: true) }

    private static let moods = [
        Mood.liked,
        Mood(id: "focus", name: "Focus", source: .playlist(id: "1", shuffled: false)),
        Mood(id: "night", name: "Night drive with a long name", source: .playlist(id: "2", shuffled: true)),
        Mood(id: "radio", name: "Like Night Drive", source: .radio(videoID: "x")),
    ]

    /// A playlist's tracks, the second one being the one that plays.
    private static func tracks(current: String) -> [Track] {
        let names: [(String, String, URL?)] = [
            ("Slow Lights", "Marigold", SnapshotCovers.marigold), ("Night Drive", "The Low Hours", artwork),
            ("A title long enough to be cut at the end of the row", "Vela feat. June Avenue", SnapshotCovers.vela),
            ("Paper Moons", "Vela", nil), ("", "", nil), ("Overpass", "June Avenue", SnapshotCovers.juneAvenue)]
        return names.enumerated().map { index, name in
            Track(index: index, videoID: index == 1 ? current : "t\(index)", title: name.0, artist: name.1,
                  artworkURL: name.2, length: "\(2 + index % 3):\(10 + index * 7)")
        }
    }

    /// Made-up timed lyrics; the track in the fixture is 18 s in, on line 4.
    private static let lyrics = Lyrics(
        videoID: "x", text: "", source: "Source: Musixmatch",
        lines: ["Streetlights counting down the road", "Radio low, the windows open all the way",
                "", "Where we go when the city sleeps", "Hold the wheel and hold the night",
                "Every song's the one we keep", "Turn it up, the road is ours", "Side B, track one, all the way home"]
            .enumerated().map { LyricLine(start: Double($0.offset * 5 + 3), text: $0.element) })

    /// Name, page, and the situation to show.
    private static var cases: [(String, Page, PlayerController)] {
        var paused = track; paused.isPlaying = false; paused.like = "LIKE" // it plays from Liked Music
        var long = track
        long.title = "Night Drive (Live at the Old Theatre, 2003, Remastered and Extended)"
        long.artist = "The Low Hours feat. Someone With A Very Long Name Indeed"
        var noArt = track; noArt.artworkURL = nil
        var ad = track; ad.isAd = true; ad.title = ""; ad.adLeft = 12; ad.adLeftAt = .distantFuture // stands still
        var adRun = ad; adRun.adIndex = 1; adRun.adCount = 2
        var loading = PlayerState(); loading.videoID = "x"
        let lists = [
            Playlist(id: "1", title: "Focus", subtitle: "Emil • 12 tracks", artworkURL: SnapshotCovers.focus),
            Playlist(id: "2", title: "Night drive with an unreasonably long playlist name", subtitle: "Someone Else • 87 tracks", artworkURL: nil),
            Playlist(id: "3", title: "Workout", subtitle: "Emil • 34 tracks", artworkURL: SnapshotCovers.workout),
        ]
        return [
            ("nowplaying-playing", .nowPlaying, .fixture(state: track, source: .mood(Mood.liked.id), playlists: lists)),
            ("nowplaying-paused", .nowPlaying, .fixture(state: paused, source: .mood(Mood.liked.id), playlists: lists)),
            ("nowplaying-buffering", .nowPlaying, .fixture(state: track, source: .mood(Mood.liked.id), playlists: lists, buffering: true)),
            ("vibe-buffering", .vibe, .fixture(state: track, source: .mood("focus"), playlists: lists, buffering: true, moods: moods)),
            ("nowplaying-long", .nowPlaying, .fixture(state: long, source: .mood(Mood.liked.id), playlists: lists)),
            ("nowplaying-noart", .nowPlaying, .fixture(state: noArt, source: .mood(Mood.liked.id), playlists: lists)),
            ("nowplaying-ad", .nowPlaying, .fixture(state: ad, source: .mood(Mood.liked.id), playlists: lists)),
            ("nowplaying-ad-run", .nowPlaying, .fixture(state: adRun, source: .mood(Mood.liked.id), playlists: lists)),
            ("vibe-ad", .vibe, .fixture(state: ad, source: .mood(Mood.liked.id), playlists: lists)),
            ("nowplaying-loading", .nowPlaying, .fixture(state: loading, source: .mood(Mood.liked.id), playlists: lists)),
            ("nowplaying-empty", .nowPlaying, .fixture(playlists: lists)),
            ("nowplaying-empty-vibes", .nowPlaying, .fixture(playlists: lists, moods: moods)),
            ("nowplaying-signedout", .nowPlaying, .fixture(account: .signedOut)),
            ("nowplaying-guest", .nowPlaying, .fixture(account: .signedOut, moods: [.liked], isGuest: true)),
            ("vibe-guest", .vibe, .fixture(account: .signedOut, moods: moods, isGuest: true)),
            ("playlists-guest", .playlists, .fixture(account: .signedOut, isGuest: true)),
            ("welcome", .nowPlaying, .fixture(account: .unknown, phase: .asleep)),
            ("welcome-long", .nowPlaying, .fixture(account: .unknown, phase: .starting, startWait: .long)),
            ("welcome-toolong", .nowPlaying, .fixture(account: .unknown, phase: .starting, startWait: .tooLong)),
            ("nowplaying-failed", .nowPlaying, .fixture(phase: .failed("YouTube Music could not be loaded. Check the connection and try again."))),
            ("vibe-playing", .vibe, .fixture(state: track, source: .mood("focus"), playlists: lists, moods: moods)),
            ("vibe-one", .vibe, .fixture(playlists: lists)),
            ("vibe-longstrip", .vibe, .fixture(state: long, source: .mood("focus"), playlists: lists, moods: moods)),
            ("vibe-radio", .vibe, .fixture(state: track, source: .radio("Night Drive"), playlists: lists, moods: moods)),
            ("vibe-none", .vibe, .fixture(playlists: lists, moods: [])),
            ("vibe-many", .vibe, .fixture(state: track, source: .mood("m3"), playlists: lists, moods: moods + (1...5).map {
                Mood(id: "m\($0)", name: "Mood \($0)", source: .playlist(id: "1", shuffled: $0 % 2 == 0))
            })),
            ("vibe-problem", .vibe, .fixture(state: paused, source: .mood(Mood.liked.id), playlists: lists,
                                            problem: "This could not be played. It may be empty or unavailable.")),
            ("playlists-playing", .playlists, .fixture(state: track, source: .playlist("1"), playlists: lists)),
            ("playlist-tracks", .playlists, .fixture(state: track, source: .playlist("1"), playlists: lists,
                                                     openPlaylist: lists[0], tracks: tracks(current: track.videoID), tracksState: .loaded)),
            ("playlist-tracks-loading", .playlists, .fixture(playlists: lists, openPlaylist: lists[1], tracksState: .loading)),
            ("playlists-loading", .playlists, .fixture(playlistsState: .loading)),
            ("playlists-failed", .playlists, .fixture(playlistsState: .failed("The list of playlists could not be loaded."))),
            ("playlists-none", .playlists, .fixture(playlists: [])),
            ("playlists-many", .playlists, .fixture(state: track, source: .playlist("7"), playlists: (1...20).map {
                Playlist(id: String($0), title: "Playlist \($0)", subtitle: "\($0 * 3) tracks",
                         artworkURL: [SnapshotCovers.focus, nil, SnapshotCovers.workout, SnapshotCovers.sideB][$0 % 4])
            })),
        ]
    }

    /// The Settings window, one file per tab.
    /// The desktop widget's views, drawn by the app at the widget sizes.
    private static func renderWidgets(into folder: URL) async {
        var playing = WidgetState()
        playing.hasTrack = true
        playing.isPlaying = true
        playing.title = "Night Drive"
        playing.artist = "The Low Hours"
        playing.source = "Liked Music"
        playing.sourceSymbol = "heart.fill"
        if let artwork, let image = await ArtworkLoader.image(for: artwork) {
            playing.artwork = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])
        }
        var long = playing
        long.title = "A title long enough to be cut at the edge of the widget"
        long.artist = "Someone feat. Someone Else"
        long.isPlaying = false
        let cases: [(String, WidgetState)] = [("playing", playing), ("paused-long", long), ("nothing", WidgetState())]
        for (family, size) in [(WidgetFamily.systemSmall, CGSize(width: 170, height: 170)),
                               (.systemMedium, CGSize(width: 364, height: 170))] {
            for (name, state) in cases {
                for (suffix, scheme, vibrant) in [("light", ColorScheme.light, false), ("dark", .dark, false),
                                                  ("vibrant", .dark, true)] {
                    // The widget's margins, and its background, which only
                    // WidgetKit draws for a real widget.
                    let renderer = ImageRenderer(content: NowPlayingWidgetView(state: state, family: family, previewVibrant: vibrant)
                        .padding(16)
                        .frame(width: size.width, height: size.height)
                        .background(NowPlayingWidgetView.backdrop(for: state, vibrant: vibrant))
                        .background(scheme == .dark ? Color(white: 0.12) : Color(white: 0.9))
                        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                        .environment(\.colorScheme, scheme))
                    renderer.scale = 2
                    guard let image = renderer.cgImage,
                          let data = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]) else { continue }
                    let family = family == .systemSmall ? "small" : "medium"
                    try? data.write(to: folder.appendingPathComponent("widget-\(family)-\(name)-\(suffix).png"))
                }
            }
        }
    }

    private static func renderSettings(into folder: URL) async {
        // -snapshotOnly filters these too, as it does the pages.
        if let only = UserDefaults.standard.string(forKey: Keys.snapshotOnly), !"settings".contains(only), !only.contains("settings") { return }
        let player = PlayerController.fixture(state: track, account: .signedIn(name: "Emil", handle: "@emil", photoURL: SnapshotCovers.account),
                                              source: .mood(Mood.liked.id))
        player.processesForSnapshot = [
            ProcessInfoRow(pid: 501, name: "B-Side", footprintBytes: 41 << 20),
            ProcessInfoRow(pid: 502, name: "WebContent", footprintBytes: 88 << 20),
            ProcessInfoRow(pid: 503, name: "GPU", footprintBytes: 16 << 20),
            ProcessInfoRow(pid: 504, name: "Networking", footprintBytes: 12 << 20),
        ]
        for tab in SettingsView.Tab.allCases {
            for (suffix, appearance) in [("light", NSAppearance.Name.aqua), ("dark", .darkAqua)] {
                // The real window, toolbar and all: the whole frame is captured.
                let (window, keep) = SettingsWindow.make(player: player, tab: tab)
                window.appearance = NSAppearance(named: appearance)
                window.setFrameOrigin(NSPoint(x: -4000, y: -4000))
                window.orderFrontRegardless()
                try? await Task.sleep(for: .seconds(0.8))
                try? await Task.sleep(for: .seconds(0.4)) // the window sizes itself to the pane
                withExtendedLifetime(keep) {}
                if let image = capture(window, frame: true) {
                    try? image.write(to: folder.appendingPathComponent("settings-\(tab.rawValue)-\(suffix).png"))
                }
                window.close()
            }
        }
        // The account tab signed out, and as a guest.
        let accounts: [(String, PlayerController)] = [
            ("signedout", .fixture(account: .signedOut)),
            ("guest", .fixture(account: .signedOut, isGuest: true)),
        ]
        for (name, signedOut) in accounts {
            for (suffix, appearance) in [("light", NSAppearance.Name.aqua), ("dark", .darkAqua)] {
                let (window, keep) = SettingsWindow.make(player: signedOut, tab: .general)
                window.appearance = NSAppearance(named: appearance)
                window.setFrameOrigin(NSPoint(x: -4000, y: -4000))
                window.orderFrontRegardless()
                try? await Task.sleep(for: .seconds(1.2))
                withExtendedLifetime(keep) {}
                if let image = capture(window, frame: true) {
                    try? image.write(to: folder.appendingPathComponent("settings-general-\(name)-\(suffix).png"))
                }
                window.close()
            }
        }
    }

    /// The New Vibe sheet in each step, as it shows over the window.
    private static func renderNewVibe(into folder: URL) async {
        let jazz = VibeSpec(
            name: "Rainy Sunday", colour: 2, tags: ["slow jazz", "rainy", "instrumental"],
            artists: ["Marigold", "Vela", "Northern Glass", "June Avenue"], vocals: .without, mix: .both,
            anchors: [Track(index: 0, videoID: "a", title: "Rain on Glass", artist: "Marigold", artworkURL: SnapshotCovers.marigold),
                      Track(index: 1, videoID: "b", title: "Slow Hours", artist: "Vela", artworkURL: nil),
                      Track(index: 2, videoID: "c", title: "Blue Window", artist: "Northern Glass", artworkURL: SnapshotCovers.vela)],
            matchedMoods: nil)
        var plain = jazz
        plain.name = "Rainy Sunday"; plain.colour = 3; plain.tags = []; plain.artists = []
        plain.matchedMoods = ["Chill", "Jazz"]
        let prompt = "Rainy Sunday morning, slow jazz, no vocals"
        let cases: [(String, NewVibeSheet)] = [
            ("describe-empty", NewVibeSheet()),
            ("describe", NewVibeSheet(prompt: prompt)),
            ("describe-quota", NewVibeSheet(prompt: prompt, quota: VibeServer.Health(open: true, perMonth: 10, left: 7))),
            ("nothing", NewVibeSheet(step: .nothing, prompt: "asdfgh qwerty")),
            ("making", NewVibeSheet(step: .making(1), prompt: prompt)),
            ("preview", NewVibeSheet(step: .preview(jazz), prompt: prompt)),
            ("preview-plain", NewVibeSheet(step: .preview(plain), prompt: prompt)),
        ]
        let player = PlayerController.fixture()
        for (name, sheet) in cases {
            for (suffix, appearance) in [("light", NSAppearance.Name.aqua), ("dark", .darkAqua)] {
                // A sheet sits on the window's own background, which a borderless
                // window's content view does not draw.
                let hosting = NSHostingController(rootView: sheet.environment(player)
                    .background(Color(nsColor: .windowBackgroundColor)))
                let window = NSWindow(contentViewController: hosting)
                window.styleMask = [.borderless]
                window.appearance = NSAppearance(named: appearance)
                window.isReleasedWhenClosed = false
                window.setFrameOrigin(NSPoint(x: -4000, y: -4000))
                window.orderFrontRegardless()
                try? await Task.sleep(for: .seconds(0.8))
                window.setContentSize(hosting.view.fittingSize)
                try? await Task.sleep(for: .seconds(0.6))
                if let image = capture(window) {
                    try? image.write(to: folder.appendingPathComponent("newvibe-\(name)-\(suffix).png"))
                }
                window.close()
            }
        }
    }

    /// The sign-in panel's bar over a blank stand-in for Google's page.
    private static func renderSignIn(into folder: URL) async {
        let page = SignInPage()
        page.host = "accounts.google.com"
        for (suffix, appearance) in [("light", NSAppearance.Name.aqua), ("dark", .darkAqua)] {
            let stand = NSView(frame: NSRect(origin: .zero, size: Theme.Size.signInPanel))
            stand.wantsLayer = true
            stand.layer?.backgroundColor = NSColor.white.cgColor // Google's page is white either way
            let window = NSWindow(contentRect: stand.frame, styleMask: [.borderless], backing: .buffered, defer: false)
            window.contentView = SignInContainer(webView: stand, page: page) {}
            window.appearance = NSAppearance(named: appearance)
            window.isReleasedWhenClosed = false
            window.setFrameOrigin(NSPoint(x: -4000, y: -4000))
            window.orderFrontRegardless()
            try? await Task.sleep(for: .seconds(0.8))
            if let image = capture(window) {
                try? image.write(to: folder.appendingPathComponent("signin-panel-\(suffix).png"))
            }
            window.close()
        }
    }

    /// Each picture of the sign-in screen's slides, as the stage shows it.
    private static func renderSignInSlides(into folder: URL) async {
        for slide in SignInSlide.allCases {
            for (suffix, appearance) in [("light", NSAppearance.Name.aqua), ("dark", .darkAqua)] {
                let hosting = NSHostingController(rootView: SignInSlideStage(slide: slide)
                    .frame(width: Theme.Size.windowStart.width, height: Theme.Size.stage + Theme.Space.l * 2)
                    .background(Theme.Colors.bg))
                let window = NSWindow(contentViewController: hosting)
                window.styleMask = [.borderless]
                window.appearance = NSAppearance(named: appearance)
                window.isReleasedWhenClosed = false
                window.setFrameOrigin(NSPoint(x: -4000, y: -4000))
                window.orderFrontRegardless()
                try? await Task.sleep(for: .seconds(1.2))
                if let image = capture(window) {
                    try? image.write(to: folder.appendingPathComponent("signin-slide-\(slide.rawValue)-\(suffix).png"))
                }
                window.close()
            }
        }
    }

    /// The like button: at rest, then a like's burst at three points of its
    /// way, its tooltip open; below, the strip's, with the tooltip above.
    /// The one-screen look: launch, playing at rest and under the pointer,
    /// and More, each in both themes.
    private static func renderOne(into folder: URL) async {
        let guess = Guess(part: .evening, weekend: false, artists: ["The Low Hours", "Marigold", "Vela", "June Avenue"],
                          listens: 120, basis: "exact")
        var paused = track; paused.isPlaying = false
        for (suffix, appearance) in [("light", NSAppearance.Name.aqua), ("dark", .darkAqua)] {
            await renderPage(.nowPlaying, player: .fixture(), name: "one-launch-\(suffix)", appearance: appearance,
                             into: folder, one: .launch(guess), size: Theme.Size.windowStart)
            await renderPage(.nowPlaying, player: .fixture(state: paused), name: "one-ready-\(suffix)", appearance: appearance,
                             into: folder, one: .ready(guess), size: Theme.Size.windowStart)
            await renderPage(.nowPlaying, player: .fixture(state: track), name: "one-rest-\(suffix)", appearance: appearance,
                             into: folder, one: .rest, size: Theme.Size.windowStart)
            await renderPage(.nowPlaying, player: .fixture(state: track), name: "one-hover-\(suffix)", appearance: appearance,
                             into: folder, one: .hover, size: Theme.Size.windowStart)
            await renderPage(.nowPlaying, player: .fixture(state: track, playlists: [
                Playlist(id: "a", title: "Late Trains"), Playlist(id: "b", title: "Slow Mornings"),
                Playlist(id: "c", title: "Run Faster"), Playlist(id: "d", title: "Kitchen Radio"),
            ]), name: "one-field-\(suffix)", appearance: appearance, into: folder, one: .field, size: Theme.Size.windowStart)
            await renderPage(.nowPlaying, player: .fixture(state: track, search: ("north", [
                MusicItem(id: 1, kind: .artist, browseID: "UC1", title: "North Pier", subtitle: "Artist"),
                MusicItem(id: 2, videoID: "v2", title: "Harbour Lights", subtitle: "Song • North Pier"),
                MusicItem(id: 3, videoID: "v3", title: "Low Tide", subtitle: "Song • North Pier"),
                MusicItem(id: 4, kind: .album, browseID: "MPREb_4", title: "Northern Rooms", subtitle: "Album • Ada Vale • 2024"),
            ]), searchState: .loaded), name: "one-found-\(suffix)", appearance: appearance, into: folder, one: .field, size: Theme.Size.windowStart)
            await renderPage(.nowPlaying, player: .fixture(account: .signedOut), name: "one-signin-\(suffix)", appearance: appearance,
                             into: folder, one: .rest, size: Theme.Size.windowStart)
            await renderPage(.nowPlaying, player: .fixture(account: .unknown, phase: .starting, startWait: .tooLong),
                             name: "one-welcome-\(suffix)", appearance: appearance, into: folder, one: .rest, size: Theme.Size.windowStart)
            await renderPage(.nowPlaying, player: .fixture(state: track), name: "one-tune-\(suffix)", appearance: appearance,
                             into: folder, one: .tune, size: Theme.Size.windowStart)
            await renderPage(.nowPlaying, player: .fixture(state: track), name: "one-more-\(suffix)", appearance: appearance,
                             into: folder, one: .more, size: Theme.Size.windowStart)
        }
        await renderPage(.nowPlaying, player: .fixture(state: track), name: "one-hover-least", appearance: .darkAqua,
                         into: folder, one: .hover)
    }

    private static func renderLike(into folder: URL) async {
        for (suffix, appearance) in [("light", NSAppearance.Name.aqua), ("dark", .darkAqua)] {
            let frames: [(Bool, Double?)] = [(false, nil), (true, 0.2), (true, 0.45), (true, 0.75)]
            let hosting = NSHostingController(rootView: VStack(spacing: Theme.Space.xl) {
                HStack(spacing: Theme.Space.xl) {
                    ForEach(frames.indices, id: \.self) { index in
                        LikeButton(liked: frames[index].0) {}
                            .environment(\.previewLikeBurst, frames[index].1)
                    }
                }
                LikeButton(liked: true, target: Theme.Size.artworkStrip) {}
                    .environment(\.previewLikeBurst, 1)
            }
            .padding(.horizontal, Theme.Space.xl)
            .padding(.vertical, Theme.Space.xl * 2)
            .background(Theme.Colors.bg))
            let window = NSWindow(contentViewController: hosting)
            window.styleMask = [.borderless]
            window.appearance = NSAppearance(named: appearance)
            window.isReleasedWhenClosed = false
            window.setFrameOrigin(NSPoint(x: -4000, y: -4000))
            window.orderFrontRegardless()
            try? await Task.sleep(for: .seconds(Theme.Motion.tooltipDelay + 0.5))
            if let image = capture(window) {
                try? image.write(to: folder.appendingPathComponent("like-\(suffix).png"))
            }
            window.close()
        }
    }

    static func render(into folder: URL) async {
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        await renderOne(into: folder)
        await renderLike(into: folder)
        await renderSignIn(into: folder)
        await renderWidgets(into: folder)
        await renderNewVibe(into: folder)
        await renderSignInSlides(into: folder)
        await renderSettings(into: folder)
        AudioOutputs.shared.sampleElsewhere = AudioOutput(id: 0, name: "AirPods Pro", symbol: "headphones", uid: "")
        await renderPage(.nowPlaying, player: .fixture(state: track, source: .mood(Mood.liked.id)),
                         name: "nowplaying-reduce-transparency", appearance: .aqua, into: folder,
                         reduceTransparency: true)
        AudioOutputs.shared.sampleElsewhere = nil
        await renderPage(.nowPlaying, player: .fixture(state: track, source: .mood(Mood.liked.id)),
                         name: "nowplaying-hover", appearance: .aqua, into: folder,
                         reduceTransparency: true, artworkHover: true)
        await renderPage(.nowPlaying, player: .fixture(state: track, source: .mood(Mood.liked.id)),
                         name: "nowplaying-hover-time", appearance: .darkAqua, into: folder,
                         reduceTransparency: true, progressHover: 0.1) // glass does not draw offscreen
        var pausedTrack = track; pausedTrack.isPlaying = false
        await renderPage(.nowPlaying, player: .fixture(state: pausedTrack, source: .mood(Mood.liked.id)),
                         name: "nowplaying-hover-paused", appearance: .darkAqua, into: folder,
                         artworkHover: true)
        var singing = track; singing.position = 18
        for (suffix, appearance) in [("light", NSAppearance.Name.aqua), ("dark", .darkAqua)] {
            await renderPage(.nowPlaying, player: .fixture(state: singing, source: .mood(Mood.liked.id), lyrics: lyrics),
                             name: "nowplaying-lyrics-\(suffix)", appearance: appearance, into: folder, showsLyrics: true)
        }
        let next = tracks(current: "").enumerated().map { offset, item in
            var item = item; item.index = offset + 4; return item
        }
        for (suffix, appearance) in [("light", NSAppearance.Name.aqua), ("dark", .darkAqua)] {
            await renderPage(.nowPlaying, player: .fixture(state: track, source: .mood(Mood.liked.id), upNext: next),
                             name: "nowplaying-queue-\(suffix)", appearance: appearance, into: folder, showsQueue: true)
        }
        await renderPage(.nowPlaying, player: .fixture(state: track, source: .mood(Mood.liked.id)),
                         name: "nowplaying-queue-empty", appearance: .darkAqua, into: folder, showsQueue: true)
        var plain = lyrics; plain.lines = []; plain.timedTried = true
        plain.text = "Plain lyrics, without timings,\nshown as text you can select.\n\nA second verse\nof made-up words."
        await renderPage(.nowPlaying, player: .fixture(state: singing, source: .mood(Mood.liked.id), lyrics: plain),
                         name: "nowplaying-lyrics-plain", appearance: .aqua, into: folder, showsLyrics: true)
        let rows: [(String, String, String, URL?)] = [
            ("Streetlights", "The Low Hours • After Midnight", "3:36", artwork),
            ("Night Drive", "The Low Hours • After Midnight", "2:55", artwork),
            ("A result with a title long enough to be cut", "The Low Hours feat. Vela • Side B", "4:07", SnapshotCovers.sideB),
            ("Radio Low", "The Low Hours • Side B", "4:07", SnapshotCovers.sideB)]
        let found = rows.enumerated().map { index, item in
                MusicItem(id: index, videoID: index == 1 ? track.videoID : "s\(index)", title: item.0,
                          subtitle: item.1, detail: item.2, artworkURL: item.3)
            }
        for (suffix, appearance) in [("light", NSAppearance.Name.aqua), ("dark", .darkAqua)] {
            await renderPage(.explore, player: .fixture(state: track, source: .other), name: "explore-empty-\(suffix)",
                             appearance: appearance, into: folder)
            await renderPage(.explore, player: .fixture(state: track, source: .other, search: ("low hours", found),
                                                        searchState: .loaded),
                             name: "explore-results-\(suffix)", appearance: appearance, into: folder)
        }
        let albums = (1...4).map {
            MusicItem(id: $0, kind: .album, playlistID: "OLAK\($0)", browseID: "MPREb\($0)",
                      title: ["After Midnight", "Side B", "An album with a longer name than most", "Early Hours"][$0 - 1],
                      subtitle: "\(2008 + $0 * 4)", artworkURL: [artwork, SnapshotCovers.sideB, nil, SnapshotCovers.vela][$0 - 1])
        }
        let related = (1...4).map {
            MusicItem(id: $0, kind: .artist, browseID: "UC\($0)", title: ["Marigold", "Vela", "June Avenue", "Northern Glass"][$0 - 1])
        }
        let artistPage = ArtistPage(id: "UClowhours", name: "The Low Hours", artworkURL: SnapshotCovers.lowHours, songsPlaylistID: "OLAKall",
                                    songs: Array(found.prefix(3)),
                                    shelves: [.init(id: 0, title: "Albums", items: albums),
                                              .init(id: 1, title: "Fans might also like", items: related)])
        let albumTracks = ["Intro", "Streetlights", "Radio Low", "Night Drive", "Side B"].enumerated().map {
            MusicItem(id: $0.offset, videoID: $0.offset == 3 ? track.videoID : "a\($0.offset)", title: $0.element,
                      subtitle: "The Low Hours", detail: "3:\(10 + $0.offset * 7)", artistID: "UClowhours")
        }
        let album = CollectionPage(id: "MPREbalbum", isAlbum: true, title: "After Midnight", subtitle: "Album • 2012",
                                   artist: "The Low Hours", artistID: "UClowhours", artworkURL: artwork, playlistID: "OLAKalbum",
                                   tracks: albumTracks)
        for (suffix, appearance) in [("light", NSAppearance.Name.aqua), ("dark", .darkAqua)] {
            await renderPage(.explore, player: .fixture(state: track, source: .other, artist: artistPage),
                             name: "explore-artist-\(suffix)", appearance: appearance, into: folder,
                             explorePath: [.artist(id: "UClowhours", name: "The Low Hours")])
            await renderPage(.explore, player: .fixture(state: track, source: .other, collection: album),
                             name: "explore-album-\(suffix)", appearance: appearance, into: folder,
                             explorePath: [.collection(id: "MPREbalbum", title: "After Midnight")])
        }
        var shelvesOnly = artistPage; shelvesOnly.songs = []
        await renderPage(.explore, player: .fixture(state: track, source: .other, artist: shelvesOnly),
                         name: "explore-artist-rows", appearance: .aqua, into: folder,
                         explorePath: [.artist(id: "UClowhours", name: "The Low Hours")])
        await renderPage(.explore, player: .fixture(search: ("low hours", []), searchState: .loading),
                         name: "explore-loading", appearance: .aqua, into: folder)
        await renderPage(.explore, player: .fixture(search: ("zzqx", []), searchState: .loaded),
                         name: "explore-nothing", appearance: .aqua, into: folder)
        await renderPage(.explore, player: .fixture(state: track, source: .other, search: ("low hours", found),
                                                    searchState: .loaded),
                         name: "explore-reduce-transparency", appearance: .aqua, into: folder, reduceTransparency: true)
        // The window dragged wider and taller: the pages fill it.
        let wide = CGSize(width: 560, height: 640)
        await renderPage(.nowPlaying, player: .fixture(state: track, source: .mood(Mood.liked.id)),
                         name: "wide-nowplaying", appearance: .aqua, into: folder, size: wide)
        await renderPage(.nowPlaying, player: .fixture(state: track, source: .mood(Mood.liked.id), upNext: next),
                         name: "wide-queue", appearance: .darkAqua, into: folder, showsQueue: true, size: wide)
        await renderPage(.vibe, player: .fixture(state: track, source: .mood("focus"), moods: moods),
                         name: "wide-vibe", appearance: .aqua, into: folder, size: wide)
        let largeLists = [Playlist(id: "1", title: "Focus", subtitle: "12 tracks", artworkURL: SnapshotCovers.focus),
                          Playlist(id: "2", title: "Night drive", subtitle: "87 tracks")]
        await renderPage(.playlists, player: .fixture(state: track, source: .playlist("1"), playlists: largeLists),
                         name: "wide-playlists", appearance: .darkAqua, into: folder, size: wide)
        // The Large size, 30% bigger.
        Theme.scale = UISize.large.scale
        await renderPage(.nowPlaying, player: .fixture(state: track, source: .mood(Mood.liked.id)),
                         name: "large-nowplaying", appearance: .aqua, into: folder, reduceTransparency: true)
        await renderPage(.nowPlaying, player: .fixture(state: singing, source: .mood(Mood.liked.id), lyrics: lyrics),
                         name: "large-lyrics", appearance: .darkAqua, into: folder, showsLyrics: true)
        await renderPage(.vibe, player: .fixture(state: track, source: .mood("focus"), moods: moods),
                         name: "large-vibe", appearance: .aqua, into: folder, reduceTransparency: true)
        await renderPage(.playlists, player: .fixture(state: track, source: .playlist("1"), playlists: largeLists),
                         name: "large-playlists", appearance: .darkAqua, into: folder, reduceTransparency: true)
        Theme.scale = UISize.small.scale
        // Glass does not draw offscreen; these show the strip's panel shape.
        let many = (1...20).map { Playlist(id: "\($0)", title: "Playlist \($0)", subtitle: "\($0 * 3) tracks", artworkURL: nil) }
        await renderPage(.playlists, player: .fixture(state: track, source: .playlist("1"), playlists: many),
                         name: "playlists-reduce-transparency", appearance: .aqua, into: folder,
                         reduceTransparency: true)
        await renderPage(.playlists, player: .fixture(state: track, source: .playlist("1"), playlists: many,
                                                      openPlaylist: many[0], tracks: tracks(current: track.videoID),
                                                      tracksState: .loaded),
                         name: "playlist-tracks-reduce-transparency", appearance: .aqua, into: folder,
                         reduceTransparency: true)
        await renderPage(.vibe, player: .fixture(state: track, source: .mood("focus"), moods: moods),
                         name: "vibe-reduce-transparency", appearance: .darkAqua, into: folder,
                         reduceTransparency: true)
        EventLog.write("snapshot: rendering \(cases.count) cases into \(folder.path)")
        NSSetUncaughtExceptionHandler { exception in
            EventLog.write("snapshot: exception \(exception.name.rawValue): \(exception.reason ?? "")")
        }
        for (name, page, player) in cases {
            for (suffix, appearance) in [("light", NSAppearance.Name.aqua), ("dark", .darkAqua)] {
                let navigation = Navigation()
                let window = NSWindow(
                    contentRect: NSRect(origin: .zero, size: Theme.Size.window),
                    styleMask: [.titled, .closable, .miniaturizable, .fullSizeContentView],
                    backing: .buffered, defer: false)
                window.titlebarAppearsTransparent = true
                window.titleVisibility = .hidden
                window.appearance = NSAppearance(named: appearance)
                window.isReleasedWhenClosed = false
                let hosting = NSHostingView(rootView: PlayerWindow()
                    .environment(player)
                    .environmentObject(navigation))
                hosting.sizingOptions = []
                hosting.frame = NSRect(origin: .zero, size: Theme.Size.window)
                window.contentView = hosting
                window.setFrameOrigin(NSPoint(x: -4000, y: -4000)) // never on screen
                window.orderFrontRegardless()
                // The paging scroll view only follows the page once it is laid
                // out; then artwork download and image decode.
                try? await Task.sleep(for: .seconds(0.3))
                navigation.page = page
                try? await Task.sleep(for: .seconds(1.5))
                if let image = capture(window) {
                    do {
                        try image.write(to: folder.appendingPathComponent("\(name)-\(suffix).png"))
                        EventLog.write("snapshot \(name)-\(suffix): \(image.count) bytes")
                    } catch {
                        EventLog.write("snapshot \(name)-\(suffix): write failed: \(error.localizedDescription)")
                    }
                } else {
                    EventLog.write("snapshot \(name)-\(suffix): capture returned nothing")
                }
                window.close()
            }
        }
    }

    /// One page in one appearance, with the accessibility settings given.
    private static func renderPage(_ page: Page, player: PlayerController, name: String,
                                   appearance: NSAppearance.Name, into folder: URL,
                                   reduceTransparency: Bool = false, artworkHover: Bool = false, progressHover: CGFloat? = nil,
                                   showsLyrics: Bool = false, showsQueue: Bool = false, one: OnePreview? = nil,
                                   explorePath: [ExploreRoute] = [], size: CGSize = Theme.Size.window) async {
        if let only = UserDefaults.standard.string(forKey: Keys.snapshotOnly), !name.contains(only) { return }
        let navigation = Navigation()
        navigation.showsLyrics = showsLyrics
        navigation.showsQueue = showsQueue
        navigation.setExplorePath(explorePath)
        let window = NSWindow(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.titled, .closable, .miniaturizable, .fullSizeContentView],
            backing: .buffered, defer: false)
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.appearance = NSAppearance(named: appearance)
        window.isReleasedWhenClosed = false
        let hosting = NSHostingView(rootView: PlayerWindow()
            .environment(player)
            .environmentObject(navigation)
            .environment(\.previewReduceTransparency, reduceTransparency)
            .environment(\.previewArtworkHover, artworkHover)
            .environment(\.previewProgressHover, progressHover)
            .environment(\.previewOne, one)
            .environment(\.previewShimmerPhase, 0.5))
        hosting.sizingOptions = []
        hosting.frame = NSRect(origin: .zero, size: size)
        window.contentView = hosting
        window.setFrameOrigin(NSPoint(x: -4000, y: -4000))
        window.orderFrontRegardless()
        try? await Task.sleep(for: .seconds(0.3))
        navigation.page = page
        try? await Task.sleep(for: .seconds(1.5))
        if let image = capture(window) {
            try? image.write(to: folder.appendingPathComponent("\(name).png"))
        }
        window.close()
    }

    private static func capture(_ window: NSWindow, frame: Bool = false) -> Data? {
        guard let view = frame ? window.contentView?.superview : window.contentView,
              let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { return nil }
        view.cacheDisplay(in: view.bounds, to: rep)
        return rep.representation(using: .png, properties: [:])
    }
}
