import SwiftUI

/// What opens from the list of everything else.
enum OnePanel: Equatable {
    case more, field, tune, lyrics, queue, playlists
}

/// The top of a screen that was opened from another: the way back, and
/// what this one is.
private struct PanelHeader: View {
    let title: String
    let back: () -> Void

    var body: some View {
        HStack {
            MonoWordButton(title: "Back", symbol: "arrow.left", action: back)
                .fixedSize() // a long title gives way, not the way back
            Spacer(minLength: Theme.Space.m)
            MonoCap(title)
        }
        .padding(.bottom, Theme.Space.xs)
    }
}

// MARK: - Tune

/// Three stops between two words: a line, and a square that sits at the
/// low end, the middle or the high end. A click or a drag moves it.
struct MonoStops: View {
    @Binding var value: Int
    let low: String
    let high: String

    var body: some View {
        VStack(spacing: Theme.Space.xs) {
            HStack {
                MonoCap(low)
                Spacer()
                MonoCap(high)
            }
            GeometryReader { geometry in
                let knob = Theme.Mono.knob
                ZStack(alignment: .leading) {
                    Rectangle().frame(height: Theme.Mono.rule)
                    HStack {
                        ForEach(0..<3, id: \.self) { stop in
                            Rectangle().frame(width: Theme.Mono.rule, height: knob)
                            if stop < 2 { Spacer() }
                        }
                    }
                    Rectangle()
                        .frame(width: knob, height: knob)
                        .offset(x: (geometry.size.width - knob) * CGFloat(value + 1) / 2)
                }
                .frame(maxHeight: .infinity)
                .contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance: 0).onChanged { drag in
                    let third = Int(drag.location.x / max(geometry.size.width, 1) * 3)
                    value = min(max(third, 0), 2) - 1
                })
            }
            .frame(height: Theme.Space.l)
        }
        .animation(.spring(duration: Theme.Motion.buttonSpring, bounce: Theme.Motion.buttonBounce), value: value)
        .accessibilityElement()
        .accessibilityLabel("\(low) to \(high)")
        .accessibilityValue(value < 0 ? low : value > 0 ? high : "Between")
        .accessibilityAdjustableAction { direction in
            value = min(max(value + (direction == .increment ? 1 : -1), -1), 1)
        }
    }
}

/// Three leanings for what fits now: how much drive, how new, with words
/// or without. Play reads the usual artists again with them in mind.
struct TuneScreen: View {
    @Environment(PlayerController.self) private var player
    let back: () -> Void
    let done: () -> Void

    @State private var arrived = false

    var body: some View {
        @Bindable var player = player
        VStack(alignment: .leading, spacing: 0) {
            PanelHeader(title: "Tune", back: back)
            VStack(spacing: Theme.Space.l) {
                MonoStops(value: $player.tune.energy, low: "Calm", high: "Drive").rise(0, shown: arrived)
                MonoStops(value: $player.tune.novelty, low: "Familiar", high: "New").rise(1, shown: arrived)
                MonoStops(value: $player.tune.voice, low: "Words", high: "No words").rise(2, shown: arrived)
            }
            .padding(.top, Theme.Space.m)
            Spacer(minLength: Theme.Space.m)
            Text(player.tune.says)
                .font(Theme.Mono.body)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.bottom, Theme.Space.s)
                .rise(3, shown: arrived)
            MonoRow(title: "Play this") {
                player.playTuned()
                done()
            }
            .rise(4, shown: arrived)
            Rectangle().frame(height: Theme.Mono.rule)
        }
        .onExitCommand(perform: back)
        .task { arrived = true }
    }
}

// MARK: - Lyrics

/// The words of the track: the line being sung stands out by its weight,
/// and the text follows it.
struct OneLyricsScreen: View {
    @Environment(PlayerController.self) private var player
    let back: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            PanelHeader(title: player.state.title, back: back)
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .onExitCommand(perform: back)
        .task(id: "\(player.state.videoID) \(player.lyrics?.videoID ?? "")") {
            player.loadLyrics()
            player.loadTimedLyrics()
        }
    }

    @ViewBuilder
    private var content: some View {
        if player.state.isAd {
            MonoCap("No lyrics during an ad")
        } else if let lyrics = player.lyrics, lyrics.videoID == player.state.videoID, player.lyricsState == .loaded {
            if lyrics.isTimed {
                timed(lyrics.lines)
            } else if !lyrics.text.isEmpty {
                ScrollView {
                    Text(lyrics.text)
                        .font(Theme.Mono.body)
                        .lineSpacing(Theme.Space.xxs)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .scrollIndicators(.never)
            } else {
                MonoCap("No lyrics for this track")
            }
        } else if case .failed = player.lyricsState {
            MonoCap("The lyrics could not be loaded")
        } else {
            MonoCap("Looking for the lyrics")
        }
    }

    private func timed(_ lines: [LyricLine]) -> some View {
        TimelineView(PlaybackSeconds(clock: player.clock)) { context in
            let sung = lines.index(at: player.position(at: context.date))
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: Theme.Space.xs) {
                        ForEach(Array(lines.enumerated()), id: \.offset) { index, line in
                            Text(line.text.isEmpty ? "·" : line.text)
                                .font(index == sung ? Theme.Mono.row : Theme.Mono.body)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .contentShape(Rectangle())
                                .onTapGesture { player.seek(to: line.start) }
                                .id(index)
                        }
                    }
                    .padding(.vertical, Theme.Space.l)
                }
                .scrollIndicators(.never)
                .onChange(of: sung) {
                    guard let sung else { return }
                    withAnimation(.easeInOut(duration: Theme.Motion.page)) { proxy.scrollTo(sung, anchor: .center) }
                }
            }
        }
    }
}

// MARK: - Up next

/// What plays after this track; a row jumps to it.
struct OneQueueScreen: View {
    @Environment(PlayerController.self) private var player
    let back: () -> Void
    let done: () -> Void

    @State private var marked: Int?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            PanelHeader(title: "Up next", back: back)
            if player.upNext.isEmpty {
                MonoCap("Nothing after this track yet")
                    .padding(.top, Theme.Space.s)
                Spacer()
            } else {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(spacing: 0) {
                            ForEach(Array(player.upNext.enumerated()), id: \.element.id) { index, track in
                                MonoRow(title: "\(track.title) — \(track.artist)", marked: index == marked) {
                                    player.playUpNext(track)
                                    done()
                                }
                                .id(index)
                            }
                            Rectangle().frame(height: Theme.Mono.rule)
                        }
                    }
                    .monoList()
                    .onChange(of: marked) {
                        guard let marked else { return }
                        withAnimation(.easeOut(duration: Theme.Mono.controls)) { proxy.scrollTo(marked) }
                    }
                }
            }
        }
        .monoListKeys(count: player.upNext.count, marked: $marked) {
            player.playUpNext(player.upNext[$0])
            done()
        }
        .onExitCommand(perform: back)
    }
}
