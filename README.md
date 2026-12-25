# B-Side

YouTube Music on a Mac with one button. B-Side opens on music that fits
the hour, plays it in a small black-and-white window, and takes well under
half the memory the web page does. Free and open source.

<p>
  <img src="docs/images/ready.png" width="200" alt="A track that fits the hour, ready behind one Play">
  <img src="docs/images/playing.png" width="200" alt="Playing: the cover, the title, the progress and the controls">
  <img src="docs/images/find.png" width="200" alt="Find: one line for a song, an artist, a playlist or a mood">
  <img src="docs/images/tune.png" width="200" alt="Tune: calm or drive, familiar or new, words or no words">
</p>

**[Download B-Side.dmg](https://github.com/anhile/b-side/releases/latest/download/B-Side.dmg)**
· macOS 14 or later · Apple silicon and Intel

## What it does

- **One button.** B-Side remembers, on your Mac, what you play and when.
  Open it and a track that suits the hour is loaded behind one Play; the
  music starts in about half a second. Come back within half an hour and
  the track you left is waiting where you left it.
- **One screen.** A cover, a title, a line of progress, in two colours.
  The cover is drawn in dots and moves a little while the song plays.
  Under it: Like, Previous, Play and Next, Lyrics, Up next, the speaker.
- **Find (Command-K).** One line takes a song, an artist, a playlist of
  yours, or a mood in your own words ("music for a long drive"). Return
  plays it.
- **Tune.** Lean what plays: calm or drive, familiar or new, with words or
  without. Skip twice in a row and B-Side turns to other artists.
- **Out of the way:** the menu bar, a desktop widget, media keys and
  AirPods, HomePod and other AirPlay speakers. Close the window and the
  music plays on.
- **Raycast:** play, pause, skip, like and pick a vibe from the
  [extension](raycast/).

B-Side plays through Google's own player in a hidden web view, without the
YouTube Music page around it: about 190 MB of memory after a fresh start,
instead of 500.

The window B-Side had before 0.4.0 (Vibes, Playlists and Explore as pages)
is still there for one release: Settings, Appearance, One screen.

## Install

Open `B-Side.dmg` and drag B-Side to Applications. The build is not signed
with an Apple certificate yet, so macOS asks once:

1. Open B-Side and click **Done** in the message macOS shows.
2. In System Settings → Privacy & Security, click **Open Anyway** next to
   B-Side.

After that B-Side updates itself: at the second launch it asks whether to
check for new versions, and installs one when you agree.

Or build it yourself; macOS does not ask about an app built on your own
Mac. You need Xcode and [XcodeGen](https://github.com/yonaskolb/XcodeGen):

```bash
./scripts/install.sh
```

Run B-Side from `/Applications`: Open at login and menu bar managers need
it there. Sign in to Google in B-Side's window, or continue as a guest:
search and radio work without an account.

## Good to know

- **Ads:** B-Side does not remove them. Without YouTube Premium you hear
  them, and B-Side says when the music comes back.
- **Privacy:** B-Side talks to Google with your own session, and to no one
  else unless you ask: LRCLIB for lyrics YouTube Music has no timing for,
  the vibe server if you turn it on, and GitHub for updates if you agree.
  No analytics. [PRIVACY.md](PRIVACY.md) has the details.
- **Words for a mood**, and Tune, are read by Apple's on-device model (macOS 26, Apple
  Intelligence on). A switch in Settings, off by default, sends the words to
  the [B-Side server](server/) instead: a larger model, 100 readings a
  month.
- **It can break.** B-Side depends on how YouTube Music's web player works
  inside, which changes without notice. It is not affiliated with Google or
  YouTube.

## Shortcuts

| | |
|---|---|
| Space | Play or pause |
| Command-Right, Command-Left | Next, previous |
| Command-L | Like |
| Command-R | Repeat |
| Command-K | Find |
| Shift-Command-V | Play Liked Music, shuffled |
| Command-Up, Command-Down | Volume |
| Up, Down, Return, Esc | In Find and More: choose a row, open it, go back |

`bside://toggle`, `next`, `previous`, `like`, `show`, `vibe` and `now`
(what fits the hour) work from anything that opens URLs.

## More

- [Troubleshooting](docs/TROUBLESHOOTING.md)
- [Architecture](docs/ARCHITECTURE.md) and [development](docs/DEVELOPMENT.md)
- [Releasing](docs/RELEASING.md), [contributing](CONTRIBUTING.md),
  [security](SECURITY.md)
- [Design](DESIGN.md), [screens](design/SCREENS.md),
  [research](docs/research/)

MIT licence, see [LICENSE](LICENSE).
