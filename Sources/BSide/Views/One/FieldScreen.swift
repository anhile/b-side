import SwiftUI

extension Notification.Name {
    /// ⌘K: the one-screen look opens its field.
    static let showField = Notification.Name("BSideShowField")
    /// The word More in the window's bar.
    static let showMore = Notification.Name("BSideShowMore")
}

/// The field: one line that takes a song, an artist, a playlist or a few
/// words for a mood, and the rows it turns into. Empty, it lists the
/// listener's own playlists. Return plays the row that is marked; the
/// arrows move the mark.
struct FieldScreen: View {
    @Environment(PlayerController.self) private var player
    @Environment(\.previewOne) private var preview
    let back: () -> Void
    let showMore: () -> Void

    @State private var query = ""
    @State private var marked = 0
    /// Return came before the search answered: its first row plays when it does.
    @State private var submitWaits = false
    @State private var arrived = false
    /// What the last finished search found. It stays while the next one
    /// is on its way, so the rows do not come and go with every letter.
    @State private var found: [MusicItem] = []
    @FocusState private var focused: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private struct Row: Identifiable {
        let id: String
        let title: String
        let value: String
        let run: () -> Void
    }

    private var words: String { query.trimmingCharacters(in: .whitespacesAndNewlines) }

    private var searching: Bool {
        !words.isEmpty && (player.lastSearch?.query != words || player.searchState == .loading)
    }

    private var rows: [Row] {
        let needle = words.lowercased()
        func fits(_ name: String) -> Bool { needle.isEmpty || name.lowercased().contains(needle) }
        var rows: [Row] = []
        let mood = Row(id: "mood", title: "Music for “\(words)”", value: "Mood") { player.playVibe(from: words) }
        // Words that describe a moment are a mood before they are a search.
        let describes = Self.describes(needle)
        if describes { rows.append(mood) }
        // Liked Music is the row of that name below, shuffled: not twice.
        for playlist in player.playlists.filter({ fits($0.title) && $0.id != Tuning.likedMusicID }).prefix(needle.isEmpty ? Tuning.fieldOwnShown : Tuning.fieldOwnFound) {
            rows.append(Row(id: "own " + playlist.id, title: playlist.title, value: "Yours") { player.play(playlist) })
        }
        if !needle.isEmpty {
            for item in found.prefix(Tuning.fieldFound) {
                rows.append(Row(id: "found \(item.id)", title: Self.title(of: item), value: item.kind.rawValue) { play(item) })
            }
        }
        let actions: [(String, () -> Void)] = [
            ("What fits now", { player.playGuess() }),
            ("Liked Music", { player.playVibe() }),
            ("Settings", { SettingsWindow.show(player: player) }),
        ]
        for (name, run) in actions where fits(name) && (!needle.isEmpty || name != "Settings") {
            rows.append(Row(id: "do " + name, title: name, value: "→", run: run))
        }
        if !needle.isEmpty, !describes { rows.append(mood) }
        return rows
    }

    /// Whether the words read as a description ("music for dota", "что-нибудь
    /// спокойное под дождь") and not as a name: a word that says so, or
    /// more words than names tend to have.
    private static func describes(_ needle: String) -> Bool {
        let tokens = needle.split(whereSeparator: { !$0.isLetter && !$0.isNumber }).map(String.init)
        guard tokens.count > 1 else { return false }
        return tokens.count >= Tuning.fieldMoodWords || tokens.contains(where: Tuning.fieldMoodCues.contains)
    }

    private func take() {
        guard !words.isEmpty, player.lastSearch?.query == words else { return }
        switch player.searchState {
        case .loaded: found = player.searchResults
        // No answer for these words: the rows of other words must not stand for them.
        case .failed: found = []
        default: break
        }
    }

    private func clear() {
        query = ""
        focused = true
    }

    /// "Title — Artist" for a song, the bare name for the rest.
    private static func title(of item: MusicItem) -> String {
        guard item.kind == .song || item.kind == .album else { return item.title }
        let parts = item.subtitle.components(separatedBy: " • ")
            .filter { !["song", "album", "single", "ep", "video"].contains($0.lowercased()) }
        guard let by = parts.first, !by.isEmpty else { return item.title }
        return "\(item.title) — \(by)"
    }

    private func play(_ item: MusicItem) {
        if item.kind == .artist { player.playArtist(named: item.title) } else { player.play(item) }
    }

    private func submit() {
        let rows = rows
        // A mood needs no search result: it does not wait for one.
        if searching, !(rows.indices.contains(marked) && rows[marked].id == "mood") {
            submitWaits = true
            return
        }
        guard rows.indices.contains(marked) else { return }
        rows[marked].run()
        back()
    }

    var body: some View {
        let rows = rows
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                MonoWordButton(title: "Back", symbol: "arrow.left", action: back)
                Spacer()
                if !searching, !words.isEmpty, case .failed = player.searchState {
                    MonoCap("Search did not answer").transition(.opacity)
                }
            }
            .padding(.bottom, Theme.Space.xs)
            HStack(spacing: Theme.Space.s) {
                TextField("", text: $query)
                    .textFieldStyle(.plain)
                    .font(Theme.Mono.title)
                    .tracking(Theme.Mono.titleTracking)
                    .focused($focused)
                    .onSubmit(submit)
                    .onKeyPress(.downArrow) {
                        marked = min(marked + 1, max(rows.count - 1, 0))
                        return .handled
                    }
                    .onKeyPress(.upArrow) {
                        marked = max(marked - 1, 0)
                        return .handled
                    }
                if !query.isEmpty {
                    Button(action: clear) {
                        // While the search is out, three dots run where the
                        // cross is; a click still empties the field.
                        Image(systemName: searching ? "ellipsis" : "xmark")
                            .symbolEffect(.variableColor.iterative, options: .repeating, isActive: searching && !reduceMotion) // tokens-ok: a symbol effect, not a colour
                            .contentTransition(.symbolEffect(.replace))
                            .font(Theme.Mono.glyph)
                            .frame(width: Theme.Mono.key, height: Theme.Mono.key)
                            .padding([.leading, .vertical], Theme.Space.xs)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(MonoPressStyle())
                    .help("Clear (Esc)")
                    .accessibilityLabel(searching ? "Searching. Clear" : "Clear")
                    .transition(.opacity)
                }
            }
            .padding(.vertical, Theme.Space.xs)
            .rise(0, shown: arrived)
            Group {
                if words.isEmpty {
                    MonoCap("A song, an artist, a playlist, or a mood in words")
                } else {
                    HStack(spacing: Theme.Mono.glyphGap) {
                        MonoKey(symbol: "return")
                        MonoCap("Plays")
                        MonoCap("·")
                        MonoKey(symbol: "arrow.up")
                        MonoKey(symbol: "arrow.down")
                        MonoCap("Choose")
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Return plays, arrows choose")
                }
            }
            .frame(height: Theme.Mono.key, alignment: .leading)
                .padding(.bottom, Theme.Space.s)
                .rise(1, shown: arrived)
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 0) {
                        ForEach(Array(rows.enumerated()), id: \.element.id) { index, row in
                            MonoRow(title: row.title, value: row.value, marked: index == marked) {
                                row.run()
                                back()
                            }
                            .id(index)
                        }
                        Rectangle().frame(height: Theme.Mono.rule)
                    }
                }
                .monoList()
                // The list follows the mark: the arrows never take it out of sight.
                .onChange(of: marked) {
                    withAnimation(.easeOut(duration: Theme.Mono.controls)) { proxy.scrollTo(marked) }
                }
                // New words start from the top, wherever the list was scrolled to.
                .onChange(of: words) { proxy.scrollTo(0, anchor: .top) }
            }
            .rise(2, shown: arrived)
        }
        .animation(.easeOut(duration: Theme.Mono.controls), value: searching)
        .animation(.easeOut(duration: Theme.Mono.controls), value: query.isEmpty)
        // Esc empties the field first, and leaves from an empty one.
        .onExitCommand { if query.isEmpty { back() } else { clear() } }
        .onChange(of: words) {
            marked = 0
            submitWaits = false
            if words.isEmpty { found = [] }
        }
        // Rows went away under the mark: it stays on the last one.
        .onChange(of: rows.count) { marked = min(marked, max(rows.count - 1, 0)) }
        .onChange(of: player.searchResults) { take() }
        .onChange(of: player.searchState) { take() }
        .onChange(of: searching) {
            guard !searching, submitWaits else { return }
            submitWaits = false
            submit()
        }
        .task(id: words) {
            // Not on every letter: when the typing rests.
            guard !words.isEmpty, preview == nil else { return }
            try? await Task.sleep(for: .seconds(Tuning.fieldRestSeconds))
            guard !Task.isCancelled else { return }
            player.search(words, kind: .all)
            take() // the same words as last time: no new answer comes
        }
        .task {
            arrived = true
            focused = true
            // A snapshot of the field with words in it.
            if preview != nil, let asked = player.lastSearch {
                query = asked.query
                found = player.searchResults
            }
            player.refreshPlaylists()
        }
    }
}

/// A key of the keyboard, drawn as one: its sign in a square of rule.
struct MonoKey: View {
    let symbol: String

    var body: some View {
        Image(systemName: symbol)
            .font(Theme.Mono.keyGlyph)
            .frame(width: Theme.Mono.key, height: Theme.Mono.key)
            .overlay { Rectangle().strokeBorder(lineWidth: Theme.Mono.rule) }
    }
}
