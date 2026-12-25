import SwiftUI

/// The top of the screens shown before there is music: the day and the time.
private struct FirstHeader: View {
    var body: some View {
        TimelineView(.everyMinute) { context in
            MonoCap(context.date.formatted(.dateTime.weekday(.abbreviated).hour().minute()))
        }
    }
}

/// A statement in the heavy face, with a sentence under it.
private struct Statement: View {
    let title: String
    let text: String
    let shown: Bool

    var body: some View {
        Text(title)
            .font(Theme.Mono.statement)
            .tracking(Theme.Mono.statementTracking)
            .lineSpacing(Theme.Mono.statementLeading)
            .minimumScaleFactor(Theme.Mono.statementShrink)
            .lineLimit(2)
            .padding(.top, Theme.Space.l)
            .rise(1, shown: shown)
        Text(text)
            .font(Theme.Mono.body)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.top, Theme.Space.s)
            .padding(.trailing, Theme.Space.xl)
            .rise(2, shown: shown)
            .id(text)
            .transition(.opacity)
    }
}

/// While the player page loads and there is no track to show yet, and when
/// it could not be loaded: the same words as the old welcome, in ink.
struct OneWelcomeScreen: View {
    @Environment(PlayerController.self) private var player
    @State private var arrived = false

    private var failed: Bool {
        if case .failed = player.phase { return true }
        return false
    }

    private var line: String {
        if case .failed(let reason) = player.phase { return reason }
        return switch player.startWait {
        case .short: "Getting the player ready."
        case .long: "Taking longer than usual."
        case .tooLong: "Still not ready. Check the connection."
        }
    }

    private var showsRetry: Bool { failed || player.startWait == .tooLong }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            FirstHeader().rise(0, shown: arrived)
            Statement(title: failed ? "Not\nconnected." : Settings.bool(Keys.wasSignedIn) ? "Welcome\nback." : "Hello.",
                      text: line, shown: arrived)
            Spacer(minLength: Theme.Space.m)
            if showsRetry {
                MonoRow(title: "Try again") { player.retry() }
                    .transition(.opacity)
                Rectangle().frame(height: Theme.Mono.rule)
            }
        }
        .animation(.easeInOut(duration: Theme.Motion.page), value: line)
        .animation(.easeInOut(duration: Theme.Motion.page), value: showsRetry)
        .task { arrived = true }
    }
}

/// Signed out: what B-Side is in two sentences, and the two ways on.
struct OneSignInScreen: View {
    @Environment(PlayerController.self) private var player
    @State private var arrived = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            FirstHeader().rise(0, shown: arrived)
            Statement(title: "One button.\nYour music.",
                      text: "B-Side plays YouTube Music, and learns what you put on at each hour. Sign in to bring your library and your likes.",
                      shown: arrived)
            Spacer(minLength: Theme.Space.m)
            VStack(alignment: .leading, spacing: 0) {
                MonoRow(title: "Sign in with Google") { player.showSignIn() }
                MonoRow(title: "Continue as a guest") { player.continueAsGuest() }
                    .help("A guest can search and play radios, without a library.")
                Rectangle().frame(height: Theme.Mono.rule)
                Text("On Google\u{2019}s own page. B-Side never sees the password.".uppercased())
                    .font(Theme.Mono.cap)
                    .tracking(Theme.Mono.capTracking)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, Theme.Space.xs)
            }
            .rise(3, shown: arrived)
        }
        .task { arrived = true }
    }
}

/// The playlists the track that plays can be added to; a row adds it, and
/// says so.
struct OnePlaylistsScreen: View {
    @Environment(PlayerController.self) private var player
    let back: () -> Void

    @State private var marked: Int?

    var body: some View {
        let video = player.state.videoID
        let holding = player.playlistsHolding[video] ?? []
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                MonoWordButton(title: "Back", symbol: "arrow.left", action: back)
                Spacer()
                MonoCap("Add to playlist")
            }
            .padding(.bottom, Theme.Space.xs)
            if player.ownPlaylists.isEmpty {
                MonoCap(player.account.isSignedIn ? "No playlists of your own yet" : "Sign in to keep playlists")
                    .padding(.top, Theme.Space.s)
                Spacer()
            } else {
                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(spacing: 0) {
                            ForEach(Array(player.ownPlaylists.enumerated()), id: \.element.id) { index, playlist in
                                let has = holding.contains(playlist.id)
                                MonoRow(title: playlist.title, value: has ? "Added" : "Add", marked: index == marked) {
                                    if !has { player.add(video, to: playlist) }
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
        .monoListKeys(count: player.ownPlaylists.count, marked: $marked) {
            let playlist = player.ownPlaylists[$0]
            if !holding.contains(playlist.id) { player.add(video, to: playlist) }
        }
        .onExitCommand(perform: back)
        .task(id: video) {
            player.refreshPlaylists()
            player.checkPlaylists(holding: video)
        }
    }
}
