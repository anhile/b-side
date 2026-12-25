import SwiftUI

/// The one-screen look (docs/plans/one-screen.md): what B-Side would put
/// on now, with one Play; then only the music; everything else in one list.
/// Two colours, ink on paper.
struct OneScreen: View {
    @Environment(PlayerController.self) private var player
    @Environment(\.previewOne) private var preview
    /// Not hidden, minimised or covered: the cover moves only then.
    let windowVisible: Bool

    @State private var panel: OnePanel?
    /// Lyrics and Up next open from More and from under the track; Back
    /// returns to where they were opened.
    @State private var fromMore = false

    private enum Shown: Equatable { case launch, playing, panel(OnePanel) }

    private var shown: Shown {
        switch preview {
        case .launch: return .launch
        case .rest, .hover, .ready: return .playing
        case .more: return .panel(.more)
        case .field: return .panel(.field)
        case .tune: return .panel(.tune)
        case nil: break
        }
        if let panel { return .panel(panel) }
        // A track that waits for Play is on the playing screen already:
        // the launch screen is only for when there is none.
        return player.hasTrack || player.isLoading ? .playing : .launch
    }

    var body: some View {
        ZStack {
            switch shown {
            case .launch:
                LaunchScreen()
                    .transition(.opacity)
            case .playing:
                PlayingScreen(moving: windowVisible) {
                    fromMore = false
                    panel = $0
                }
                .transition(.opacity)
            case .panel(.more):
                MoreScreen(back: { panel = nil }, open: {
                    fromMore = true
                    panel = $0
                })
                    .transition(.opacity)
            case .panel(.field):
                FieldScreen(back: { panel = nil }, showMore: { panel = .more })
                    .transition(.opacity)
            case .panel(.tune):
                TuneScreen(back: { panel = .more }, done: { panel = nil })
                    .transition(.opacity)
            case .panel(.lyrics):
                OneLyricsScreen(back: { panel = fromMore ? .more : nil })
                    .transition(.opacity)
            case .panel(.playlists):
                OnePlaylistsScreen(back: { panel = .more })
                    .transition(.opacity)
            case .panel(.queue):
                OneQueueScreen(back: { panel = fromMore ? .more : nil }, done: { panel = nil })
                    .transition(.opacity)
            }
        }
        .modifier(OnePage())
        .animation(.easeInOut(duration: Theme.Motion.page), value: shown)
        .onReceive(NotificationCenter.default.publisher(for: .showField)) { _ in panel = panel == .field ? nil : .field }
        .onReceive(NotificationCenter.default.publisher(for: .showMore)) { _ in panel = panel == .more ? nil : .more }
        .task {
            // The guess follows the hour while the window is open.
            while !Task.isCancelled {
                player.prepareGuess()
                try? await Task.sleep(for: .seconds(60))
            }
        }
    }
}

/// The page every screen of the look is set on: paper to the window's
/// edges, ink, the one margin.
struct OnePage: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(.horizontal, Theme.Mono.margin)
            .padding(.bottom, Theme.Mono.margin)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .foregroundStyle(Theme.Mono.ink)
            .background(Theme.Mono.paper)
    }
}

/// The height the playing screen needs besides its cover, margin included;
/// zero from the screens that have no cover.
struct OneRestKey: PreferenceKey {
    static let defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = max(value, nextValue()) }
}

/// What a snapshot shows of the one-screen look.
enum OnePreview: Equatable {
    case launch(Guess)
    /// A track that waits for Play, put there by the guess.
    case ready(Guess)
    case rest, hover, more, field, tune
}

private struct OnePreviewKey: EnvironmentKey {
    static let defaultValue: OnePreview? = nil
}

extension EnvironmentValues {
    var previewOne: OnePreview? {
        get { self[OnePreviewKey.self] }
        set { self[OnePreviewKey.self] = newValue }
    }
}

// MARK: - Parts

/// Small capitals in the fixed-width face.
struct MonoCap: View {
    let text: String

    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text.uppercased())
            .font(Theme.Mono.cap)
            .tracking(Theme.Mono.capTracking)
            .lineLimit(1)
    }
}

/// A word that is a button: it dips when pressed, and is underlined under
/// the pointer. A symbol before or after it is a system one, drawn at the
/// letters' size and weight, on their line.
struct MonoWordButton: View {
    let title: String
    var symbol: String?
    var symbolAfter = false
    let action: () -> Void

    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            HStack(alignment: .center, spacing: Theme.Mono.glyphGap) {
                if let symbol, !symbolAfter { glyph(symbol) }
                Text(title.uppercased())
                    .font(Theme.Mono.cap)
                    .tracking(Theme.Mono.capTracking)
                    .lineLimit(1)
                if let symbol, symbolAfter { glyph(symbol) }
            }
            .padding(.vertical, Theme.Space.xxs)
            .overlay(alignment: .bottom) {
                Rectangle()
                    .frame(height: Theme.Mono.rule)
                    .scaleEffect(x: hovering ? 1 : 0, anchor: .leading)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(MonoPressStyle())
        .onHover { hovering = $0 }
        .animation(.easeOut(duration: Theme.Mono.controls), value: hovering)
        .pointingHand()
    }

    private func glyph(_ name: String) -> some View {
        Image(systemName: name)
            .font(Theme.Mono.glyph)
            .contentTransition(.symbolEffect(.replace))
    }
}

/// A symbol that is a button: the row under the track. It grows a little
/// under the pointer and dips when pressed; `large` is for the three that
/// move through the music.
struct MonoIconButton: View {
    let symbol: String
    let label: String
    var large = false
    let action: () -> Void

    @State private var hovering = false
    @Environment(\.isEnabled) private var enabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(large ? Theme.Mono.transport : Theme.Mono.icon)
                .contentTransition(.symbolEffect(.replace))
                .frame(width: Theme.Mono.iconTarget, height: Theme.Mono.iconTarget)
                .scaleEffect(hovering && enabled && !reduceMotion ? Theme.Mono.iconHover : 1)
                .contentShape(Rectangle())
        }
        .buttonStyle(MonoPressStyle())
        .onHover { hovering = $0 }
        .animation(.spring(duration: Theme.Motion.buttonSpring, bounce: Theme.Motion.buttonBounce), value: hovering)
        .pointingHand()
        .help(label)
        .accessibilityLabel(label)
    }
}

/// The keys of a list of rows: the arrows mark one and Return opens it,
/// as in the field. No row is marked until an arrow is pressed.
private struct MonoListKeys: ViewModifier {
    let count: Int
    @Binding var marked: Int?
    let run: (Int) -> Void
    @FocusState private var focused: Bool

    func body(content: Content) -> some View {
        content
            .focusable()
            .focused($focused)
            .focusEffectDisabled()
            .onKeyPress(.downArrow) {
                if count > 0 { marked = min((marked ?? -1) + 1, count - 1) }
                return .handled
            }
            .onKeyPress(.upArrow) {
                if count > 0 { marked = max((marked ?? count) - 1, 0) }
                return .handled
            }
            .onKeyPress(.return) {
                guard let marked, marked < count else { return .ignored }
                run(marked)
                return .handled
            }
            .onChange(of: count) { if let marked, marked >= count { self.marked = count > 0 ? count - 1 : nil } }
            .task { focused = true }
    }
}

extension View {
    func monoListKeys(count: Int, marked: Binding<Int?>, run: @escaping (Int) -> Void) -> some View {
        modifier(MonoListKeys(count: count, marked: marked, run: run))
    }

    /// A list of rows: room at its sides for a marked row's ink, which
    /// reaches past the margin the words stand on.
    func monoList() -> some View {
        contentMargins(.horizontal, Theme.Mono.rowBleed, for: .scrollContent)
            .padding(.horizontal, -Theme.Mono.rowBleed)
            .scrollIndicators(.never)
    }
}

/// Dips when pressed and springs back.
struct MonoPressStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? Theme.Mono.pressScale : 1)
            .animation(.spring(duration: Theme.Motion.buttonSpring, bounce: Theme.Motion.buttonBounce), value: configuration.isPressed)
    }
}

/// A row of a list: a rule above, a name, and a value or an arrow at the
/// end. Under the pointer the end moves a little; pressed, the row inverts.
struct MonoRow: View {
    let title: String
    var value = "→"
    /// The row Return would play, in the field: inverted, as when pressed.
    var marked = false
    let action: () -> Void

    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: Theme.Space.xs) {
                Text(title)
                    .font(Theme.Mono.row)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    // The name steps in under the pointer. What is at the
                    // right edge stays: moved, the list's edge would cut it.
                    .offset(x: hovering && !marked ? Theme.Mono.arrowNudge : 0)
                Spacer(minLength: Theme.Space.xs + Theme.Mono.arrowNudge)
                Group {
                    if value == "→" {
                        Image(systemName: "arrow.right").font(Theme.Mono.glyph)
                    } else {
                        MonoCap(value)
                    }
                }
            }
            .padding(.vertical, Theme.Mono.rowPadding)
            .foregroundStyle(marked ? Theme.Mono.paper : Theme.Mono.ink)
            // The words keep their place; the ink reaches past them into the margin.
            // It also covers the rule of the row below, which is narrower
            // than the ink and would notch its lower corners.
            .background {
                (marked ? Theme.Mono.ink : Theme.Mono.paper)
                    .padding(.horizontal, -Theme.Mono.rowBleed)
                    .padding(.bottom, marked ? -Theme.Mono.rule : 0)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(RowStyle())
        .overlay(alignment: .top) { Rectangle().frame(height: Theme.Mono.rule) }
        .onHover { hovering = $0 }
        .animation(.spring(duration: Theme.Motion.buttonSpring, bounce: Theme.Motion.buttonBounce), value: hovering)
        .animation(.easeOut(duration: Theme.Motion.buttonDown), value: marked)
        .zIndex(marked ? 1 : 0) // over the row below, whose paper would cover that
        .pointingHand()
    }

    private struct RowStyle: ButtonStyle {
        func makeBody(configuration: Configuration) -> some View {
            configuration.label
                .foregroundStyle(configuration.isPressed ? Theme.Mono.paper : Theme.Mono.ink)
                .background { (configuration.isPressed ? Theme.Mono.ink : Theme.Mono.paper).padding(.horizontal, -Theme.Mono.rowBleed) }
                .animation(.easeOut(duration: Theme.Motion.buttonDown), value: configuration.isPressed)
        }
    }
}

/// Rises into place and fades in, a little after the one before it.
private struct Rise: ViewModifier {
    let order: Int
    let shown: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .opacity(shown ? 1 : 0)
            .offset(y: shown || reduceMotion ? 0 : Theme.Mono.riseOffset)
            .animation(.easeOut(duration: Theme.Mono.riseDuration).delay(Double(order) * Theme.Mono.riseStagger), value: shown)
    }
}

extension View {
    func rise(_ order: Int, shown: Bool) -> some View { modifier(Rise(order: order, shown: shown)) }
}

// MARK: - Launch

/// What fits now, and why, with one Play; under it, other ways to start.
struct LaunchScreen: View {
    @Environment(PlayerController.self) private var player
    @Environment(\.previewOne) private var preview
    @State private var arrived = false

    private var shownGuess: Guess? {
        if case .launch(let fixed) = preview { return fixed }
        return player.guess
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            TimelineView(.everyMinute) { context in
                MonoCap(context.date.formatted(.dateTime.weekday(.abbreviated).hour().minute()))
            }
            .rise(0, shown: arrived)
            if let shownGuess {
                Text(shownGuess.title())
                    .font(Theme.Mono.statement)
                    .tracking(Theme.Mono.statementTracking)
                    .lineSpacing(Theme.Mono.statementLeading)
                    .minimumScaleFactor(Theme.Mono.statementShrink)
                    .lineLimit(2)
                    .padding(.top, Theme.Space.l)
                    .rise(1, shown: arrived)
                Text(shownGuess.reason)
                    .font(Theme.Mono.body)
                    .lineLimit(3)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, Theme.Space.s)
                    .padding(.trailing, Theme.Space.xl)
                    .rise(2, shown: arrived)
            }
            Spacer(minLength: Theme.Space.m)
            MonoPlayButton(waiting: player.isStartingGuess || player.isLoading) {
                if let shownGuess { player.play(shownGuess) } else { player.playVibe() }
            }
            .frame(maxWidth: .infinity)
            .rise(3, shown: arrived)
            Spacer(minLength: Theme.Space.m)
            VStack(spacing: 0) {
                MonoRow(title: "Liked Music") { player.playVibe() }
                if let problem = player.problem {
                    MonoCap(problem).frame(maxWidth: .infinity, alignment: .leading).padding(.top, Theme.Space.xs)
                }
            }
            .rise(4, shown: arrived)
        }
        .task { arrived = true }
    }
}

/// The one button: a disc of ink with Play cut out of it. It grows a
/// little under the pointer and dips when pressed; while the music is
/// being found, three dots run in place of the triangle.
struct MonoPlayButton: View {
    let waiting: Bool
    let action: () -> Void

    @State private var hovering = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle().fill(Theme.Mono.ink)
                if waiting {
                    Image(systemName: "ellipsis")
                        .symbolEffect(.variableColor.iterative, options: .repeating, isActive: !reduceMotion) // tokens-ok: a symbol effect, not a colour
                        .transition(.scale.combined(with: .opacity))
                } else {
                    Image(systemName: "play.fill")
                        .offset(x: Theme.Mono.playGlyph / 12) // the triangle's weight sits left of its box
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .font(.system(size: Theme.Mono.playGlyph, weight: .bold))
            .foregroundStyle(Theme.Mono.paper)
            .frame(width: Theme.Mono.play, height: Theme.Mono.play)
            .scaleEffect(hovering && !reduceMotion ? Theme.Mono.hoverScale : 1)
            .contentShape(Circle())
        }
        .buttonStyle(MonoPressStyle())
        .disabled(waiting)
        .onHover { hovering = $0 }
        .animation(.spring(duration: Theme.Motion.buttonSpring, bounce: Theme.Motion.buttonBounce), value: hovering)
        .animation(.easeInOut(duration: Theme.Mono.controls), value: waiting)
        .pointingHand()
        .help(waiting ? "Finding the music" : "Play")
        .accessibilityLabel("Play")
    }
}

// MARK: - Playing

/// Only the music: the cover, the title, the progress. The controls come
/// with the pointer and leave a moment after it; paused, they stay.
struct PlayingScreen: View {
    @Environment(PlayerController.self) private var player
    @Environment(\.previewOne) private var preview
    let moving: Bool
    /// Lyrics or Up next, straight from the row under the track.
    var open: (OnePanel) -> Void = { _ in }

    @State private var hovering = false
    @State private var lingering = false
    @State private var scrub: Double?
    @State private var speakerAnchor = ScreenAnchor()
    @State private var wordsHeight: CGFloat = 0
    @State private var controlsHeight: CGFloat = 0

    private var controlsShown: Bool {
        if preview == .hover { return true }
        if preview == .rest { return false }
        if case .ready = preview { return true }
        return hovering || lingering || !player.state.isPlaying
    }

    private var isPlaying: Bool {
        if case .ready = preview { return false }
        return player.state.isPlaying
    }

    private var sourceLine: String {
        if case .ready(let guess) = preview { return guess.cap() }
        // What went wrong, or that music is being found, is said here:
        // with a track on, nothing else on the screen would show it.
        if let problem = player.problem { return problem }
        if player.isLoading, player.hasTrack { return "Finding the music" }
        return player.sourceLine
    }

    private var title: String {
        if player.state.isAd { return "Advertisement" }
        return player.state.title.isEmpty ? player.titleWhileLoading : player.state.title
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            DitheredCover(url: player.state.artworkURL, moving: moving && player.state.isPlaying && !player.state.isBuffering)
                .overlay {
                    // Paused, the one button lies on the cover.
                    if !isPlaying {
                        MonoPlayButton(waiting: player.isLoading) { player.togglePlayPause() }
                            .padding(Theme.Mono.playRing)
                            .background(Theme.Mono.paper, in: Circle())
                            .transition(.scale(scale: Theme.Mono.playLeaves).combined(with: .opacity))
                    }
                }
                .contentShape(Rectangle())
                .onTapGesture { player.togglePlayPause() }
                // In a window too short for it the cover is smaller, and
                // keeps to the left edge everything else hangs on.
                .frame(maxWidth: .infinity, alignment: .leading)
                .layoutPriority(-1)
            VStack(alignment: .leading, spacing: 0) {
            // Where this music comes from; its room is kept when it is empty.
            Text((sourceLine.isEmpty ? " " : sourceLine).uppercased())
                .font(Theme.Mono.cap)
                .tracking(Theme.Mono.capTracking)
                .lineLimit(2) // a problem can take two
                .padding(.top, Theme.Space.s)
                .id(sourceLine)
                .transition(.opacity)
            Text(title)
                .font(Theme.Mono.title)
                .tracking(Theme.Mono.titleTracking)
                // One line, always: a second one took its height from the
                // cover, and covers came out in different sizes. A long
                // title is set a little smaller, then cut; the pointer shows it whole.
                .lineLimit(1)
                .minimumScaleFactor(Theme.Mono.titleShrink)
                .help(title)
                .padding(.top, Theme.Space.xxs)
                .id(title)
                .transition(.opacity)
            Text(player.state.isAd ? player.state.title : player.state.artist)
                .font(Theme.Mono.body)
                .lineLimit(1)
                .padding(.top, Theme.Space.xxs / 2)
            }
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { wordsHeight = $0 }
            Spacer(minLength: Theme.Space.s)
            VStack(spacing: 0) {
            progress
            // Like on the left; the three that move through the music in
            // the middle; on the right, what is asked for most from More.
            // Targets side by side, no gaps: at the window's least width the
            // middle three and the right three must not meet.
            HStack(spacing: 0) {
                MonoIconButton(symbol: player.state.isLiked ? "heart.fill" : "heart", label: player.state.isLiked ? "Liked" : "Like") {
                    player.toggleLike()
                }
                .disabled(player.state.isAd)
                Spacer()
                MonoIconButton(symbol: "quote.bubble", label: "Lyrics") { open(.lyrics) }
                MonoIconButton(symbol: "list.bullet", label: "Up next") { open(.queue) }
                MonoIconButton(symbol: "airplayaudio", label: "Speaker") { speakerAnchor.center.map(player.showAirPlay) }
                    .background(ScreenAnchorView(anchor: speakerAnchor))
            }
            // The outer symbols stand on the margins, not half a target inside them.
            .padding(.horizontal, -Theme.Mono.glyphGap)
            .overlay {
                HStack(spacing: Theme.Space.xs) {
                    MonoIconButton(symbol: "backward.fill", label: "Previous", large: true) { player.previous() }
                        .disabled(!player.state.hasPrevious)
                    MonoIconButton(symbol: isPlaying ? "pause.fill" : "play.fill", label: isPlaying ? "Pause" : "Play", large: true) {
                        player.togglePlayPause()
                    }
                    MonoIconButton(symbol: "forward.fill", label: "Next", large: true) { player.next() }
                        .disabled(!player.state.hasNext)
                }
            }
            .padding(.top, Theme.Space.xs)
            .opacity(controlsShown ? 1 : 0)
            .offset(y: controlsShown ? 0 : Theme.Space.xxs)
            .allowsHitTesting(controlsShown)
            }
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { controlsHeight = $0 }
        }
        // What the screen needs under a cover as wide as the page: the
        // window is never shorter than that, so the cover is never smaller.
        .preference(key: OneRestKey.self, value: wordsHeight + Theme.Space.s + controlsHeight + Theme.Mono.margin)
        .animation(.easeOut(duration: Theme.Mono.controls), value: controlsShown)
        .animation(.spring(duration: Theme.Motion.buttonSpring, bounce: Theme.Motion.buttonBounce), value: isPlaying)
        .animation(.easeOut(duration: Theme.Mono.controls), value: sourceLine)
        .animation(.easeInOut(duration: Theme.Motion.page), value: title)
        .contentShape(Rectangle())
        .onHover { inside in
            hovering = inside
            guard !inside else { return }
            lingering = true
            Task {
                try? await Task.sleep(for: .seconds(Theme.Mono.controlsLinger))
                lingering = false
            }
        }
    }

    /// A hairline the whole width, thick as far as the track has played;
    /// a click or a drag along it seeks.
    private var progress: some View {
        TimelineView(PlaybackSeconds(clock: player.clock)) { context in
            let duration = player.state.duration
            let position = scrub ?? min(player.position(at: context.date), max(duration, 0))
            GeometryReader { geometry in
                let done = duration > 0 ? geometry.size.width * position / duration : 0
                ZStack(alignment: .leading) {
                    Rectangle().frame(height: Theme.Mono.progress)
                    Rectangle().frame(width: max(done, 0), height: Theme.Mono.progressDone)
                }
                .frame(maxHeight: .infinity)
                .contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        guard duration > 0, !player.state.isAd else { return }
                        scrub = min(max(value.location.x / geometry.size.width, 0), 1) * duration
                    }
                    .onEnded { _ in
                        if let scrub { player.seek(to: scrub) }
                        scrub = nil
                    })
            }
            .frame(height: Theme.Space.m)
        }
    }
}

// MARK: - More

/// Everything else, as one plain list: a name, and what it is set to.
struct MoreScreen: View {
    @Environment(PlayerController.self) private var player
    @ObservedObject private var outputs = AudioOutputs.shared
    @AppStorage(Keys.oneScreen, store: Settings.defaults) private var oneScreen = true
    let back: () -> Void
    let open: (OnePanel) -> Void

    @State private var arrived = false
    @State private var speakerAnchor = ScreenAnchor()
    @State private var marked: Int?

    private var sleep: String {
        guard let until = player.sleepAt else { return "Off" }
        return "\(max(1, Int((until.timeIntervalSinceNow / 60).rounded(.up)))) min"
    }

    private var speaker: String {
        if player.isOnAirPlay { return "AirPlay" }
        return outputs.devices.first { $0.id == outputs.current }?.name ?? "This Mac"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            MonoWordButton(title: "Back", symbol: "arrow.left", action: back)
                .padding(.bottom, Theme.Space.xs)
            ScrollViewReader { proxy in
                ScrollView {
                    // Each minute: the sleep timer's row counts down.
                    TimelineView(.everyMinute) { _ in
                        let items = items
                        VStack(spacing: 0) {
                            ForEach(Array(items.enumerated()), id: \.element.title) { index, item in
                                MonoRow(title: item.title, value: item.value, marked: index == marked, action: item.run)
                                    .background { if index == 0 { ScreenAnchorView(anchor: speakerAnchor) } }
                                    .rise(index, shown: arrived)
                                    .id(index)
                            }
                            Rectangle().frame(height: Theme.Mono.rule)
                        }
                    }
                }
                .monoList()
                .onChange(of: marked) {
                    guard let marked else { return }
                    withAnimation(.easeOut(duration: Theme.Mono.controls)) { proxy.scrollTo(marked) }
                }
            }
        }
        .monoListKeys(count: items.count, marked: $marked) { items[$0].run() }
        .onExitCommand(perform: back)
        .task { arrived = true }
    }

    private struct Item {
        let title: String
        var value = "→"
        let run: () -> Void
    }

    /// The rows, top to bottom; the speaker's is first (its place on the
    /// screen is where the list of speakers opens).
    private var items: [Item] {
        var items = [
            Item(title: "Speaker", value: speaker) { speakerAnchor.center.map(player.showAirPlay) },
            Item(title: "Tune") { open(.tune) },
            Item(title: "Lyrics") { open(.lyrics) },
            Item(title: "Up next") { open(.queue) },
            Item(title: "Add to playlist") { open(.playlists) },
            Item(title: "Sleep timer", value: sleep) { player.stepSleepTimer() },
            Item(title: "What fits now") {
                player.playGuess()
                back()
            },
        ]
        if let title = player.continueTitle {
            items.append(Item(title: "Continue: \(title)") {
                player.continueLast()
                back()
            })
        }
        items.append(Item(title: "Settings") { SettingsWindow.show(player: player) })
        items.append(Item(title: "The old window") {
            oneScreen = false
            back()
        })
        return items
    }
}
