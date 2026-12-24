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
        for playlist in player.playlists.filter({ fits($0.title) }).prefix(needle.isEmpty ? Tuning.fieldOwnShown : Tuning.fieldOwnFound) {
            rows.append(Row(id: "own " + playlist.id, title: playlist.title, value: "Yours") { player.play(playlist) })
        }
        if !needle.isEmpty {
            for item in Self.artistFirst(found, for: needle).prefix(Tuning.fieldFound) {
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
        if !needle.isEmpty {
            rows.append(Row(id: "mood", title: "Music for “\(words)”", value: "Mood") { player.playVibe(from: words) })
        }
        return rows
    }

    /// The artist the words mean goes before their songs: the one whose
    /// name the words are, or whose song the search put first.
    private static func artistFirst(_ items: [MusicItem], for needle: String) -> [MusicItem] {
        guard let at = items.firstIndex(where: { $0.kind == .artist }), at > 0 else { return items }
        let artist = items[at]
        let name = artist.title.lowercased()
        let named = name.contains(needle) || needle.contains(name)
        let sings = items.first { $0.kind == .song }.map { !$0.artistID.isEmpty && $0.artistID == artist.browseID } ?? false
        guard named || sings else { return items }
        var items = items
        items.remove(at: at)
        items.insert(artist, at: 0)
        return items
    }

    private func take() {
        guard !words.isEmpty, player.lastSearch?.query == words, player.searchState == .loaded else { return }
        found = player.searchResults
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
        if searching {
            submitWaits = true
            return
        }
        let rows = rows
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
                if searching { MonoCap("Searching").transition(.opacity) }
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
                        Image(systemName: "xmark")
                            .font(Theme.Mono.glyph)
                            .padding(Theme.Space.xs)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(MonoPressStyle())
                    .help("Clear (Esc)")
                    .accessibilityLabel("Clear")
                    .transition(.opacity)
                }
            }
            .padding(.vertical, Theme.Space.xs)
            .rise(0, shown: arrived)
            MonoCap(words.isEmpty ? "A song, an artist, a playlist, or a mood in words" : "Return plays · arrows choose")
                .padding(.bottom, Theme.Space.s)
                .rise(1, shown: arrived)
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(Array(rows.enumerated()), id: \.element.id) { index, row in
                        MonoRow(title: row.title, value: row.value, marked: index == marked) {
                            row.run()
                            back()
                        }
                    }
                    Rectangle().frame(height: Theme.Mono.rule)
                }
            }
            .scrollIndicators(.never)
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
            player.refreshPlaylists()
        }
    }
}
