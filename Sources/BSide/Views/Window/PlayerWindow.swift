import SwiftUI

/// The main window: the bar with the page tabs, the four pages, and the
/// strip with what is playing under the pages that are not Now Playing.
struct PlayerWindow: View {
    @Environment(PlayerController.self) private var player
    @EnvironmentObject private var navigation: Navigation

    /// The hidden title bar still counts as a safe area at the top. The
    /// content goes under it, and the window must not grow by its height.
    @State private var topInset = Theme.Size.titleBar
    /// The artwork's colour, over the top of the window while Now Playing
    /// shows: from the title bar down to just above the track's name.
    @State private var tint: Color?
    /// Starts where the last window content had it, at this scale, so the
    /// content built again at a new size shows the colour at once.
    @State private var tintBottom: CGFloat = PlayerWindow.lastTintBottom * Theme.scale
    private static var lastTintBottom: CGFloat = 0
    /// The height under the bar, which every page is given.
    @State private var pagesHeight: CGFloat?
    /// Not hidden, minimised or covered by other windows.
    @State private var windowVisible = true
    @State private var width: CGFloat = 0
    /// What the one-screen look's playing screen needs besides its cover.
    @State private var oneRest: CGFloat = 0
    /// The least height at which that screen's cover is as wide as the
    /// page: the bar, the cover, the rest. Zero when it is not shown.
    private var oneHeight: CGFloat {
        guard oneScreen, oneRest > 0, width > 0 else { return 0 }
        return min(barHeight + width - 2 * Theme.Mono.margin + oneRest, Theme.Size.windowMax.height)
    }
    @Environment(\.openWindow) private var openWindow
    /// The one-screen look, while it is being built: Settings, General.
    @AppStorage(Keys.oneScreen, store: Settings.defaults) private var oneScreenOn = true
    @Environment(\.previewOne) private var previewOne
    /// The old pages' snapshots are of the old pages, whatever the setting.
    private var oneScreen: Bool { previewOne != nil || (oneScreenOn && !Settings.isSnapshot) }

    var body: some View {
        VStack(spacing: 0) {
            // A glass bar the height of the title bar: traffic lights on the
            // left, the page icons on the right, the window dragged by the rest.
            DragHandle()
                // The page's name after the traffic lights, where a window
                // has its title; the icons at the other end are the buttons.
                .overlay(alignment: .leading) {
                    Text((navigation.page ?? .nowPlaying).title)
                        .font(Theme.Text.label)
                        .foregroundStyle(Theme.Colors.text)
                        .id(navigation.page)
                        .transition(.opacity)
                        .padding(.leading, Theme.Size.trafficLights)
                        .opacity(player.coversPages || oneScreen ? 0 : 1)
                        .allowsHitTesting(false) // the bar under it moves the window
                        .animation(.easeOut(duration: Theme.Motion.page), value: navigation.page)
                }
                .overlay(alignment: .trailing) {
                    PageTabs(page: $navigation.page)
                        .padding(.trailing, Theme.Space.xs)
                        .opacity(player.coversPages || oneScreen ? 0 : 1)
                        .allowsHitTesting(!player.coversPages && !oneScreen)
                }
                // One screen: the two ways to everything else, on the
                // traffic lights' line, at the margin the page keeps.
                .overlay(alignment: .trailing) {
                    if oneScreen, !player.coversPages {
                        HStack(spacing: Theme.Space.m) {
                            MonoWordButton(title: "Find", symbol: "magnifyingglass") { NotificationCenter.default.post(name: .showField, object: nil) }
                                .help("Find music (⌘K)")
                            MonoWordButton(title: "More", symbol: "ellipsis") { NotificationCenter.default.post(name: .showMore, object: nil) }
                        }
                        .foregroundStyle(Theme.Mono.ink)
                        .padding(.trailing, Theme.Mono.margin)
                    }
                }
                .frame(height: barHeight)
                // Playlists and Explore put their own bar right under it.
                .barGlass(joined: Page.withBar.contains(navigation.page) ? .bottom : [], hidden: player.coversPages || oneScreen)
                // Over the pages, so a tab's tooltip is not under a Vibe tile.
                .zIndex(1)
            ZStack {
                if player.showsWelcome {
                    Group {
                        if oneScreen { OneWelcomeScreen().modifier(OnePage()) } else { WelcomeScreen() }
                    }
                    .transition(.opacity)
                } else if player.showsSignIn {
                    Group {
                        if oneScreen { OneSignInScreen().modifier(OnePage()) } else { SignInScreen() }
                    }
                    .transition(.opacity)
                } else if oneScreen {
                    OneScreen(windowVisible: windowVisible)
                        .transition(.opacity)
                } else {
                    pages
                        .transition(.opacity)
                }
            }
            .animation(.easeInOut(duration: Theme.Motion.page), value: player.showsWelcome)
            .animation(.easeInOut(duration: Theme.Motion.page), value: player.showsSignIn)
            // The pages take the height left under the bar, however little.
            // Without this, a page taller than the window at its least size
            // made the whole column taller, and the window centred it: the
            // bar slid up under the title bar and the strip off the bottom.
            .frame(minHeight: 0, maxHeight: .infinity, alignment: .top) // tokens-ok: zero is not a size, it lets the pages shrink
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { pagesHeight = $0 }
                .overlay(alignment: .bottom) {
                    VStack(spacing: Theme.Space.xs) {
                        if let notice = player.notice {
                            NoticeView(text: notice)
                                .transition(.opacity)
                        }
                        footer
                    }
                    .padding(.bottom, Theme.Space.xs)
                    .animation(.easeInOut(duration: Theme.Motion.feedback), value: showsFooter)
                    .animation(.easeOut(duration: Theme.Motion.page), value: player.notice)
                }
                .sheet(item: $navigation.newPlaylist) { request in
                    PlaylistNameSheet(request: request)
                        .environment(player)
                }
                .sheet(item: $navigation.renamingPlaylist) { playlist in
                    PlaylistNameSheet(renaming: playlist)
                        .environment(player)
                }
        }
        .background {
            // The sign-in screen's wash runs on under the title bar.
            if player.showsSignIn, !oneScreen { SignInScreen.wash.transition(.opacity) }
        }
        .animation(.easeInOut(duration: Theme.Motion.page), value: player.showsSignIn)
        .background(oneScreen ? Theme.Mono.paper : Theme.Colors.bg)
        .coordinateSpace(name: "window")
        .onPreferenceChange(TintBottomKey.self) { tintBottom = $0; Self.lastTintBottom = $0 / Theme.scale }
        .ignoresSafeArea(edges: .top)
        // Dragged to any size between the two; starts in between.
        .frame(minWidth: Theme.Size.window.width, idealWidth: Theme.Size.windowStart.width, maxWidth: Theme.Size.windowMax.width,
               minHeight: max(Theme.Size.window.height, oneHeight) - topInset, idealHeight: Theme.Size.windowStart.height - topInset,
               maxHeight: Theme.Size.windowMax.height - topInset)
        .onGeometryChange(for: CGFloat.self) { $0.safeAreaInsets.top } action: { topInset = $0 }
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
        .onPreferenceChange(OneRestKey.self) {
            oneRest = $0
            EventLog.write(String(format: "layout\tone screen: %.0f under the cover, window %.0f wide, at least %.0f tall, pages %.0f", $0, width, oneHeight, pagesHeight ?? 0))
        }
        .background(WindowSetup())
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didChangeOcclusionStateNotification)) { note in
            guard let window = note.object as? NSWindow, window === MainWindow.window else { return }
            windowVisible = window.occlusionState.contains(.visible)
        }
        .task {
            guard !Settings.isSnapshot else { return }
            // As a launch argument it also reaches a scratch run's settings.
            // `-oneScreen NO` on the command line, for a test run of the old pages.
            if Settings.isScratch, UserDefaults.standard.object(forKey: Keys.oneScreen) != nil {
                oneScreenOn = UserDefaults.standard.bool(forKey: Keys.oneScreen)
            }
            player.start()
            StatusMenu.shared.install(player: player) {
                if !MainWindow.show() { openWindow(id: "main") }
            }
            SpaceKey.install { player.togglePlayPause() }
            SwipeBack.install { [navigation, player] in
                // The old window's pages only; the one-screen look keeps them hidden.
                guard !player.coversPages, !Settings.bool(Keys.oneScreen) else { return false }
                switch navigation.page {
                case .explore where !navigation.explorePath.isEmpty:
                    navigation.exploreBack()
                case .playlists where player.openPlaylist != nil:
                    player.closePlaylist()
                default:
                    return false
                }
                return true
            }
            Capture.schedule(navigation: navigation)
        }
        .onReceive(NotificationCenter.default.publisher(for: AppDelegate.urlCommand)) { note in
            guard let name = note.object as? String, let command = WidgetCommand(rawValue: name) else { return }
            if command == .show { navigation.page = .nowPlaying }
            if command == .vibe, let id = note.userInfo?[AppDelegate.vibeKey] as? String {
                player.playVibe(id: id)
            } else {
                player.perform(command)
            }
            TrackNotifier.shared.onOpen = {
                if !MainWindow.show() { openWindow(id: "main") }
                navigation.page = .nowPlaying
            }
        }
        .task(id: player.state.artworkURL) {
            tint = player.hasTrack ? await ArtworkTint.color(for: player.state.artworkURL) : nil
        }
    }

    /// The glass bar with the page tabs: the system's title bar, or taller at
    /// the Large size, where the tabs grow and the traffic lights do not.
    private var barHeight: CGFloat { max(topInset, Theme.Size.tabBar) }

    /// Part of the Now Playing page, so it leaves with the page instead of
    /// fading out over the next one. The page starts under the title bar,
    /// whose glass keeps the plain background.
    private var tintLayer: some View {
        (shownTint ?? Theme.Colors.bg)
            .opacity(shownTint != nil ? Theme.Tint.opacity : 0)
            .frame(height: max(tintBottom - barHeight, 0))
            .animation(.easeInOut(duration: Theme.Motion.tintChange), value: shownTint)
    }

    /// The colour found for this artwork, or the one already known for it:
    /// the window's content built again (a new size) starts with it, with
    /// no fade.
    private var shownTint: Color? {
        tint ?? (player.hasTrack ? ArtworkTint.cached(for: player.state.artworkURL) : nil)
    }

    /// All four pages stay built, so each keeps its place (a scroll, a
    /// search, an open album) while another shows. Changing pages is a
    /// fade: the page left goes at once, the new one fades in, and nothing
    /// slides. No swipe between pages: they are sections, not a deck.
    private var pages: some View {
        let current = navigation.page ?? .nowPlaying
        return ZStack(alignment: .top) {
            ForEach(Page.allCases) { item in
                let shown = item == current
                page(item)
                    // The height is given: a page that wants more runs off
                    // the bottom, not under the bar or past the window.
                    .frame(maxWidth: .infinity)
                    .frame(height: pagesHeight, alignment: .top)
                    .opacity(shown ? 1 : 0)
                    .allowsHitTesting(shown)
                    .accessibilityHidden(!shown)
                    .zIndex(shown ? 1 : 0)
                    .animation(shown ? .easeOut(duration: Theme.Motion.pageFadeIn) : nil, value: current)
            }
        }
    }

    private func page(_ page: Page) -> some View {
        Group {
            switch page {
            case .vibe: VibePage()
            case .explore: ExplorePage()
            case .playlists: PlaylistsPage()
            case .nowPlaying: NowPlayingPage()
            }
        }
        // Vibe and Playlists let their lists run under the glass strip and
        // keep the room as scroll margin; Now Playing is pushed up instead.
        .environment(\.footerRoom, footerRoom(on: page))
        .environment(\.pageShown, windowVisible && navigation.page == page)
        .padding(.bottom, page == .nowPlaying ? footerRoom(on: page) : 0)
        .background(alignment: .top) {
            if page == .nowPlaying { tintLayer }
        }
        .animation(.easeInOut(duration: Theme.Motion.feedback), value: player.problem)
    }

    /// Vibe and Playlists always keep the strip's place, so their lists do
    /// not jump when music starts. Now Playing is that content already and
    /// takes the whole height, unless there is a problem to show.
    private func footerRoom(on page: Page) -> CGFloat {
        // The strip, the gap under it, and as much again above it.
        page != .nowPlaying || player.problem != nil ? Theme.Size.stripHeight + Theme.Space.xs * 2 : 0
    }

    /// Nothing under Welcome and the sign-in screen: they speak for the
    /// player themselves.
    private var showsFooter: Bool {
        guard !player.coversPages, !oneScreen else { return false }
        return player.problem != nil || ((player.hasTrack || player.isLoading) && navigation.page != .nowPlaying)
    }

    /// The strip shows on Vibe and Playlists while something plays; Now
    /// Playing is that content already. A glass panel of its own, 8 inside
    /// the window edges, over the bottom of the pages. Settings live in the
    /// menu bar and under Command-comma.
    @ViewBuilder
    private var footer: some View {
        if showsFooter {
            footerContent
                .frame(height: Theme.Size.stripHeight)
                .glass(in: RoundedRectangle(cornerRadius: Theme.Radius.m, style: .continuous))
                .padding(.horizontal, Theme.Space.xs)
                .transition(.opacity)
        }
    }

    private var footerContent: some View {
        HStack(alignment: .center, spacing: Theme.Space.xs) {
            if let problem = player.problem {
                Label(problem, systemImage: "exclamationmark.triangle")
                    .font(Theme.Text.caption)
                    .foregroundStyle(Theme.Colors.textMuted)
                    .lineLimit(2)
                    .help(problem)
                    .padding(.leading, Theme.Space.xs)
                Spacer(minLength: 0)
            } else if player.hasTrack || player.isLoading, navigation.page != .nowPlaying {
                NowPlayingStrip { navigation.page = .nowPlaying }
                    .padding(.horizontal, Theme.Space.xxs) // artwork and buttons fill the panel's height
            }
        }
    }
}

/// The window's own colour behind the content, which SwiftUI does not expose.
private struct WindowSetup: NSViewRepresentable {
    final class View: NSView {
        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            guard let window else { return }
            window.backgroundColor = NSColor(named: "bg") // tokens-ok
            MainWindow.attach(window)
        }
    }

    func makeNSView(context: Context) -> View { View() }
    func updateNSView(_ nsView: View, context: Context) {}
}

/// The strip with the dots moves the window, since there is no title bar.
/// Only that strip: with the whole background movable, a click that moves
/// by a pixel becomes a window drag, and buttons and sliders miss it.
private struct DragHandle: NSViewRepresentable {
    final class View: NSView {
        override func mouseDown(with event: NSEvent) {
            window?.performDrag(with: event)
        }
    }

    func makeNSView(context: Context) -> View { View() }
    func updateNSView(_ nsView: View, context: Context) {}
}

/// How much of a page's bottom the glass strip covers. Pages with a list
/// use it as scroll margin, so the list runs under the glass and its last
/// row can still scroll clear of it; other states keep out of it.
/// Whether a page is the one on screen in a visible window. Endless
/// animations (the record, a playing tile's speaker) run only then.
private struct PageShownKey: EnvironmentKey {
    static let defaultValue = true
}

extension EnvironmentValues {
    var pageShown: Bool {
        get { self[PageShownKey.self] }
        set { self[PageShownKey.self] = newValue }
    }
}

private struct FooterRoomKey: EnvironmentKey {
    static let defaultValue: CGFloat = 0
}

extension EnvironmentValues {
    var footerRoom: CGFloat {
        get { self[FooterRoomKey.self] }
        set { self[FooterRoomKey.self] = newValue }
    }
}
