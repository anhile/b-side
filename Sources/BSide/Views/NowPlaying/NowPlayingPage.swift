import AppKit
import SwiftUI

/// One job: see what plays and control it.
struct NowPlayingPage: View {
    @Environment(PlayerController.self) private var player
    @EnvironmentObject private var navigation: Navigation

    /// Set while the user drags the slider, so reports do not fight the drag.
    @State private var scrub: Double?
    @State private var showsVolume = false
    @State private var tintBottom: CGFloat = 0
    @State private var hoveringArtwork = false
    @Environment(\.previewArtworkHover) private var previewArtworkHover
    @Environment(\.pageShown) private var pageShown
    @ObservedObject private var outputs = AudioOutputs.shared
    /// The "…" button, for the AirPlay list that opens at it.
    @State private var menuAnchor = ScreenAnchor()
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        if let blocked = blockingState(for: player) {
            blocked
        } else if player.hasTrack || player.isLoading {
            content
        } else {
            nothingPlaying
        }
    }

    private var content: some View {
        VStack(spacing: 0) {
            artworkZone
                .layoutPriority(1) // the record takes the free height, not the gaps
            // The title as far below the colour's edge as the artist is
            // above the progress line (the bar's frame reaches 8 past it).
            Spacer(minLength: Theme.Space.l)
            // The track's name from the left edge, and what can be done
            // with the track after it: Like and the menu, always in view.
            HStack(spacing: 0) {
                VStack(alignment: .leading, spacing: Theme.Space.xxs) {
                    MarqueeText(text: title, font: Theme.Text.title, color: Theme.Colors.text)
                        .help(title)
                    if player.state.isAd, player.state.adLeft >= 0 {
                        AdCountdown(font: Theme.Text.body)
                    } else if player.showsBuffering, let wait = player.waitText {
                        Text(wait)
                            .font(Theme.Text.body)
                            .foregroundStyle(Theme.Colors.textMuted)
                    } else if player.state.artistID.isEmpty || player.state.isAd {
                        Text(subtitle)
                            .font(Theme.Text.body)
                            .foregroundStyle(Theme.Colors.textMuted)
                            .lineLimit(1)
                            .help(subtitle)
                    } else {
                        // The artist's page on Explore; Back there returns here.
                        Button { navigation.open(.artist(id: player.state.artistID, name: subtitle)) } label: {
                            LinkText(text: subtitle)
                        }
                        .buttonStyle(.plain)
                        .pointingHand()
                        .help("Show \(subtitle)")
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                likeButton
                trackMenu
            }
            .padding(.leading, Theme.Space.m)
            // The menu's dots sit over the middle of the Up Next circle.
            .padding(.trailing, Theme.Space.m + (Theme.Size.transportBar - Theme.Size.transportTarget) / 2)
            // s to the bar's frame, which reaches 8 past the line: as far
            // from the artist to the line as from the colour to the title.
            Spacer(minLength: Theme.Space.s)
            progress
                .padding(.horizontal, Theme.Space.m)
            Spacer(minLength: Theme.Space.m)
            transport
                .padding(.horizontal, Theme.Space.m)
                .padding(.bottom, Theme.Space.m) // as far from the bottom as from the sides
            // Along the bottom, what it plays from: the strip's line, on a
            // bar of its own, for the page that has no strip. At the other
            // end, where the sound goes when not to the Mac's own speakers.
            if player.sourceLabel != nil || outputs.elsewhere != nil || player.isOnAirPlay {
                HStack(spacing: Theme.Space.xs) {
                    if let label = player.sourceLabel {
                        // A click goes to the source; a radio has no page.
                        let goes = label.kind != .radio && !label.destination.isEmpty
                        Button { navigation.open(source: label, player: player) } label: {
                            SourceLine(label: label, font: Theme.Text.label)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .pointingHand(goes)
                        .disabled(!goes)
                        .id(label)
                        .transition(.opacity)
                        .help(goes ? "Show \(label.name)" : label.text)
                    }
                    Spacer(minLength: 0)
                    if player.isOnAirPlay {
                        Label("AirPlay", systemImage: "airplayaudio")
                            .font(Theme.Text.label)
                            .foregroundStyle(Theme.Colors.textMuted)
                            .help("Playing on an AirPlay speaker")
                    } else if let device = outputs.elsewhere {
                        Label(device.name, systemImage: device.symbol)
                            .font(Theme.Text.label)
                            .foregroundStyle(Theme.Colors.textMuted)
                            .lineLimit(1)
                            .help("Playing on \(device.name)")
                    }
                }
                .padding(.horizontal, Theme.Space.m)
                .frame(height: Theme.Size.sourceBar)
                .frame(maxWidth: .infinity)
                .barGlass(joined: .bottom)
                // A wash of the source's colour over the glass, fading
                // downward from the rule above it, so the line belongs to
                // what plays and does not sit on the page as a slab.
                .overlay {
                    LinearGradient(colors: [sourceColour.opacity(Theme.Opacity.sourceWash), sourceColour.opacity(0)],
                                   startPoint: .top, endPoint: .bottom)
                        .allowsHitTesting(false)
                }
                .overlay(alignment: .top) { sourceColour.opacity(Theme.Opacity.sourceRule).frame(height: Theme.Size.hairline) }
                .animation(.easeInOut(duration: Theme.Motion.page), value: player.sourceLabel)
            }
        }
    }

    /// The source's colour, for the bottom line; the muted text colour when
    /// only the output device is on it.
    private var sourceColour: Color {
        player.sourceLabel.map { SourceLine.colour(of: $0, in: colorScheme) } ?? Theme.Colors.textMuted
    }

    /// Opens the list of what plays next in the artwork's place, and closes
    /// it; orange while it shows. Its circle mirrors the speaker's.
    private var queueButton: some View {
        TransportButton(symbol: "list.bullet", label: showsQueue ? "Hide Up Next" : "Up Next",
                        target: Theme.Size.transportBar,
                        color: showsQueue ? Theme.Colors.accentText : Theme.Colors.text) {
            navigation.showsQueue.toggle()
        }
        .disabled(player.state.isAd)
        .glass(in: Circle())
    }

    /// Orange and filled once liked. An ad cannot be liked: the button
    /// keeps its place and goes away.
    private var likeButton: some View {
        LikeButton(liked: player.state.isLiked) { player.toggleLike() }
        .opacity(player.state.isAd ? 0 : 1)
        .disabled(player.state.isAd)
    }

    /// The zone the artwork's colour fills: from the top of the page to just
    /// under the artwork. While the pointer is over it, a dark veil covers
    /// all of it, with Lyrics and Repeat in the middle. Lyrics take the
    /// artwork's place, in the same frame, so nothing else moves. In a tall
    /// window the artwork can grow no further than the width lets it, and
    /// the room left goes around it.
    private var artworkZone: some View {
        VStack(spacing: 0) {
            Spacer(minLength: Theme.Space.m)
            ArtworkWithRecord(url: player.state.artworkURL, spinning: player.state.isPlaying && pageShown)
                .opacity(showsLyrics || showsQueue ? 0 : 1)
                // The colour reaches to here, not to the zone's end.
                .onGeometryChange(for: CGFloat.self) { $0.frame(in: .named("window")).maxY } action: { tintBottom = $0 }
            Spacer(minLength: 0)
        }
        .overlay {
            if showsQueue {
                UpNextList()
                    .clipped() // at the title bar's edge
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: Theme.Motion.page), value: showsQueue)
        // The whole zone, so the lines scroll out under the title bar's edge
        // rather than being cut in the middle of the colour.
        .overlay {
            if showsLyrics {
                LyricsView()
                    .padding(.horizontal, Theme.Space.m)
                    .clipped() // at the title bar's edge
                    .transition(.opacity)
            }
        }
        .overlay(alignment: .topTrailing) {
            if showsLyrics {
                TransportButton(symbol: "quote.bubble.fill", label: "Hide Lyrics") {
                    navigation.showsLyrics = false
                }
                .glass(in: Circle())
                .padding(.top, Theme.Space.xs)
                .padding(.trailing, Theme.Space.m)
                .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: Theme.Motion.page), value: showsLyrics)
        // The next track has none: back to the record.
        .onChange(of: player.lyricsAvailable) {
            if showsLyrics, player.lyricsAvailable == false { navigation.showsLyrics = false }
        }
        .preference(key: TintBottomKey.self, value: tintBottom)
        .overlay {
            if showsArtworkActions {
                ZStack {
                    Theme.Colors.shadow.opacity(Theme.Opacity.scrim)
                    artworkActions
                }
                .environment(\.colorScheme, .dark) // light glass and icons on the veil
                .transition(.opacity)
            }
        }
        .contentShape(Rectangle())
        .onHover { hoveringArtwork = $0 }
        .animation(.easeOut(duration: Theme.Motion.feedback), value: showsArtworkActions)
    }

    private var showsArtworkActions: Bool {
        !showsLyrics && !showsQueue && (hoveringArtwork || previewArtworkHover)
    }

    private var showsLyrics: Bool { navigation.showsLyrics }
    private var showsQueue: Bool { navigation.showsQueue && !player.state.isAd }

    private var artworkActions: some View {
        HStack(spacing: Theme.Space.s) {
            if player.lyricsAvailable == true {
                TransportButton(symbol: "quote.bubble", label: "Lyrics",
                                glyph: Theme.Size.playGlyph, target: Theme.Size.artworkAction) {
                    navigation.showsLyrics = true
                }
                .glass(in: Circle())
            }
            // Off, All, One in turn; orange while on.
            TransportButton(symbol: player.repeatMode.symbol, label: "Repeat: \(player.repeatMode.title)",
                            glyph: Theme.Size.playGlyph, target: Theme.Size.artworkAction,
                            color: player.repeatMode == .off ? Theme.Colors.text : Theme.Colors.accent) {
                player.repeatMode = player.repeatMode.next
            }
            .glass(in: Circle())
        }
    }

    /// An ad is named as such; its own title, if any, goes to the second line.
    private var title: String {
        if player.state.isAd { return "Advertisement" }
        return player.state.title.isEmpty ? player.titleWhileLoading : player.state.title
    }

    private var subtitle: String {
        player.state.isAd ? player.state.title : player.state.artist
    }

    /// Laid out as Welcome and signing in (StageLayout): the record with
    /// the first Vibe tiles fanned out behind it as sleeves, and the two
    /// ways to start, in the words and icons of the pages they lead to.
    private var nothingPlaying: some View {
        StageLayout(title: "Nothing playing",
                    text: player.isGuest ? "Add a vibe from a track,\nor sign in for your library."
                                         : "Pick a vibe or a playlist.\nThe record waits for you.") {
            RecordWithSleeves(sleeves: StageSleeve.vibes(of: player))
        } actions: {
            Button { player.playVibe() } label: { Label("Play Vibe", systemImage: Page.vibe.symbol) }
                .buttonStyle(FilledButtonStyle(prominent: true))
                .disabled(player.vibeMood == nil)
            // A guest has no playlists: the way to them is signing in.
            if player.isGuest {
                Button("Sign In\u{2026}") { player.showSignIn() }
                    .buttonStyle(QuietButtonStyle(font: Theme.Text.body))
            } else {
                Button("Open Playlists") { navigation.page = .playlists }
                    .buttonStyle(QuietButtonStyle(font: Theme.Text.body))
            }
        }
    }

    private var progress: some View {
        TimelineView(PlaybackSeconds(clock: player.clock)) { context in
            let duration = player.state.duration
            let position = scrub ?? min(player.position(at: context.date), max(duration, 0))
            ProgressBar(position: position, duration: duration, time: time,
                        onScrub: { scrub = $0 },
                        onCommit: { target in
                            player.seek(to: target)
                            scrub = nil
                        })
                .disabled(duration <= 0 || player.state.isAd)
                .environment(\.progressWaiting, player.showsBuffering)
        }
    }

    /// Previous, Play and Next share one glass capsule, centred; the speaker
    /// has its own circle on the left and Up Next one on the right.
    /// All three are the same height.
    private var transport: some View {
        // Each button is as tall as the capsule, so its hover fills it and
        // the end ones follow the capsule's rounding.
        HStack(spacing: Theme.Space.xxs) {
            TransportButton(symbol: "backward.fill", label: "Previous", target: Theme.Size.transportBar) { player.previous() }
            TransportButton(symbol: player.state.isPlaying ? "pause.fill" : "play.fill",
                            label: player.state.isPlaying ? "Pause" : "Play",
                            glyph: Theme.Size.playGlyph, target: Theme.Size.transportBar) { player.togglePlayPause() }
            TransportButton(symbol: "forward.fill", label: "Next", target: Theme.Size.transportBar) { player.next() }
                .disabled(!player.state.hasNext)
        }
        .frame(height: Theme.Size.transportBar)
        .glass(in: Capsule())
        .frame(maxWidth: .infinity)
        .overlay(alignment: .leading) { volumeButton }
        .overlay(alignment: .trailing) { queueButton }
    }

    /// The menu every track has, with Lyrics, Up Next and Repeat in it. No
    /// Like: the heart is next to it, and Command-L is in the Playback menu.
    private var trackMenu: some View {
        Menu {
            TrackMenu(videoID: player.state.isAd ? "" : player.state.videoID, title: player.state.title,
                      artist: player.state.artist,
                      artistID: player.state.artistID, albumID: player.state.albumID, showsLike: false) {
                // A track without lyrics has no Lyrics item at all.
                if showsLyrics || player.lyricsAvailable == true {
                    Button { navigation.showsLyrics.toggle() } label: {
                        Label(showsLyrics ? "Hide Lyrics" : "Show Lyrics", systemImage: "quote.bubble")
                    }
                }
                Button { navigation.showsQueue.toggle() } label: {
                    Label(showsQueue ? "Hide Up Next" : "Show Up Next", systemImage: "list.bullet")
                }
                Picker(selection: Binding(get: { player.repeatMode }, set: { player.repeatMode = $0 })) {
                    ForEach(RepeatMode.allCases) { Text($0.title).tag($0) }
                } label: {
                    Label("Repeat", systemImage: player.repeatMode.symbol)
                }
                .pickerStyle(.menu)
                soundOutput
            }
        } label: {
            Image(systemName: "ellipsis")
                .font(.system(size: Theme.Size.transportGlyph, weight: .semibold))
                .foregroundStyle(Theme.Colors.textMuted)
                .frame(width: Theme.Size.transportTarget, height: Theme.Size.transportTarget)
                .contentShape(Circle())
        }
        .menuStyle(.button)
        .buttonStyle(PressableStyle())
        .menuIndicator(.hidden)
        .background(ScreenAnchorView(anchor: menuAnchor))
        .pointingHand()
        .help("More")
        .accessibilityLabel("More")
    }

    /// Where the Mac's sound goes: the outputs it has, the one in use
    /// checked, then the way to AirPlay speakers and the paired Bluetooth
    /// devices that are not connected.
    private var soundOutput: some View {
        Menu {
            ForEach(outputs.devices) { device in
                Toggle(isOn: Binding(get: { device.id == outputs.current }, set: { _ in outputs.select(device) })) {
                    Label(device.name, systemImage: device.symbol)
                }
            }
            .onAppear { outputs.refreshPaired() }
            Divider()
            // A HomePod is an output only after macOS itself has picked it,
            // so the list above lacks it; this one is WebKit's, and sends
            // only B-Side's sound.
            Button { menuAnchor.center.map(player.showAirPlay) } label: {
                Label("AirPlay Speakers…", systemImage: "airplayaudio")
            }
            .disabled(!player.hasTrack)
            if outputs.listsPaired {
                ForEach(outputs.paired) { device in
                    Button { outputs.connect(device) } label: {
                        Label("Connect \(device.name)", systemImage: "headphones")
                    }
                }
            } else {
                // The one place macOS asks about Bluetooth.
                Button { outputs.showBluetooth() } label: {
                    Label("Connect a Bluetooth Device…", systemImage: "dot.radiowaves.left.and.right")
                }
            }
        } label: {
            Label("Sound Output", systemImage: "hifispeaker.2")
        }
    }

    /// The speaker opens a small vertical slider above it, as in YouTube Music.
    private var volumeButton: some View {
        TransportButton(symbol: volumeSymbol, label: "Volume", target: Theme.Size.transportBar) {
            // Not a toggle: a click while the popover is open already closes
            // it, and toggling would open it again.
            showsVolume = true
        }
        .glass(in: Circle())
        .help("Volume: \(Int(player.volume))%")
        .accessibilityValue("\(Int(player.volume)) percent")
        .popover(isPresented: $showsVolume, arrowEdge: .top) {
            VStack(spacing: Theme.Space.xs) {
                TransportButton(symbol: volumeSymbol, label: player.volume > 0 ? "Mute" : "Unmute") {
                    player.toggleMute()
                }
                VerticalSlider(value: Binding(get: { player.volume }, set: { player.volume = $0 }), range: 0...100)
                    .frame(width: Theme.Size.volumeGlyph, height: Theme.Size.volumeSlider)
                    .accessibilityLabel("Volume")
                    .accessibilityValue("\(Int(player.volume)) percent")
            }
            .padding(Theme.Space.s)
        }
    }

    private var volumeSymbol: String {
        switch player.volume {
        case ..<1: return "speaker.slash.fill"
        case ..<34: return "speaker.wave.1.fill"
        case ..<67: return "speaker.wave.2.fill"
        default: return "speaker.wave.3.fill"
        }
    }

    private func time(_ seconds: Double) -> String {
        guard seconds.isFinite, seconds >= 0 else { return "0:00" }
        let total = Int(seconds)
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}

/// How far down the window the artwork's colour reaches, reported by the
/// Now Playing page.
struct TintBottomKey: PreferenceKey {
    static let defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = max(value, nextValue()) }
}
