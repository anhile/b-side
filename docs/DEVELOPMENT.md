# Development

Building, running and checking B-Side. How the code is laid out is in
[ARCHITECTURE.md](ARCHITECTURE.md).

## Build

You need Xcode and [XcodeGen](https://github.com/yonaskolb/XcodeGen)
(`brew install xcodegen`). There are no other dependencies. The Xcode project
is generated from [project.yml](../project.yml) and is not in the repository.

```bash
./scripts/build.sh
```

The app lands in `build/Build/Products/Release/B-Side.app`. The script uses
`/Applications/Xcode.app` directly if `xcode-select` still points at the
Command Line Tools.

```bash
open build/Build/Products/Release/B-Side.app
```

`./scripts/install.sh` builds, replaces the copy in `/Applications` and opens
it. Use that copy for everyday listening: a copy run from the build folder
is not the app as far as macOS goes, so Open at login and menu bar managers
(Hidden Bar on macOS 27 hides its icon) misbehave.

To work in Xcode, run `xcodegen generate` and open `BSide.xcodeproj`. New
files under `Sources/BSide` are picked up when the project is generated
again.

## Checks before a change is done

There is no unit test target. A change is checked in three ways.

**1. The design check.** Fails on raw colours, fonts, spacing and sizes in
the views; see [DESIGN.md](../DESIGN.md), Enforcement.

```bash
./scripts/check-design.sh
```

**2. Snapshots.** The app renders every page in every state, light and dark,
with fixture data, into a folder and quits. It runs next to your own copy of
B-Side and touches neither the player nor your settings.

```bash
build/Build/Products/Release/B-Side.app/Contents/MacOS/B-Side -snapshot /tmp/b-side-shots
```

- Render before and after a change and compare the files. A change that
  should not alter a screen leaves its file the same byte for byte. Only the
  animated states differ between runs (`explore-empty-*`, `explore-loading`,
  the loading skeletons, `settings-diagnostics-*`, `settings-vibes-*`).
- A new state of a screen gets a fixture in
  [Snapshots.swift](../Sources/BSide/Design/Snapshots.swift).
- The reviewed set is kept in `design/audit/`; update the files a change
  alters.
- Snapshots do not show glass, edge fades or animation: check those in the
  running app.

**3. A muted run and the event log.** Playback is checked without the screen:
start the app muted with launch arguments, then read what it did.

```bash
build/Build/Products/Release/B-Side.app/Contents/MacOS/B-Side -muted YES -listTracks LM -playTrack 0
```

```bash
tail -30 "$HOME/Library/Application Support/B-Side/events.log"
```

Quit your own copy of B-Side first: two copies would both claim the media
keys. For a change to player.js, also run `node --check` on it; a syntax
error there stops the whole player.

## Launch arguments

Every setting can be given as a launch argument (`-name value`), and some
exist only as arguments:

| Argument | Effect |
|---|---|
| `-vibe YES` | Starts the first vibe at launch |
| `-play <id or URL>` | Starts a video ID, playlist ID, or URL at launch. `LM` is Liked Music |
| `-startIndex 48` | Starts a playlist at this track, counting from 0 |
| `-resume YES` | Presses Play on the track restored from the last session |
| `-startHidden YES` | Starts in the menu bar without the window, as a login launch does |
| `-muted YES` | Mutes the player; decoding still runs, so memory is comparable |
| `-volume 30` | Volume at launch, 0 to 100 |
| `-forceAudioOnly NO` | Plays videos at normal quality, for comparison |
| `-page explore` | Opens the window on this page: `nowPlaying`, `vibe`, `playlists`, `explore` |
| `-listTracks LM` | Opens this playlist's track list at launch |
| `-playTrack 3` | With `-listTracks`, plays the list from this track, counting from 0 |
| `-makeVibe "<words>"` | Makes a vibe from these words once the page is ready, and writes it to the log |
| `-vibeServerURL <url>` | Reads vibes on the server at this address, e.g. `http://localhost:3000` |
| `-url <url>` | Loads this URL instead of the player page (`about:blank` measures the floor) |
| `-snapshot <folder>` | Renders every page and state as PNG into the folder and quits |
| `-snapshotOnly <words>` | With `-snapshot`: only the pages whose file name has the words in it |
| `-proxy 127.0.0.1:8899` | Sends the page and every other request through an HTTP CONNECT proxy, for trying a slow or broken network |
| `-captureTo <folder> -captureAt 5,20,60` | Writes pictures of the real window, every page, at those seconds after launch; the window is moved off the screen |
| `-captureSize 500x700` | With `-captureTo`: the window at that size first |
| `-scratch YES` | Settings, vibes and the last session come from a throwaway domain, so a test run leaves yours alone (the Google session is shared either way) |
| `-freshStart YES` | A first launch: scratch settings and a Google session that lives only in memory, so the run starts signed out and leaves the real session alone. Scratch and fresh runs share one domain (`com.anhile.bside.snapshot`): run them one after another, not side by side |
| `-airPlayTest 12` | Opens the list of AirPlay speakers that many seconds after the page is ready, and writes the app's windows to the event log |
| `-oneScreen NO` | The old window with its pages, in a `-scratch` run; the one-screen look is the default |
| `-playGuess YES` | Plays what the listening memory says fits now, once the page is ready |
| `-keepScratch YES` | A scratch run starts from what the last one left, its last session too: for trying what a relaunch does |
| `-skipTwice YES` | With `-pressPlay`: Next twice, four seconds apart, after Play: the guess should turn to another artist |
| `-tuneTest 2,1,2` | Plays what fits now leaned as Tune would (calm to drive, familiar to new, words to no words; each 0, 1 or 2) once the page is ready. One reading by the vibe server |
| `-pressPlay 12` | Presses the launch screen's Play this many seconds after the page is ready: with `-oneScreen YES`, the log then says how long the music took (`start`) |
| `-guessTest YES` | Writes to the event log what the listening memory would put on at each part of a weekday and of a weekend day. With `-scratch`, the memory is a copy made from the event log |
| `-memoryTest YES` | With `-scratch` only: a made-up hour of listening goes through the memory; the event log shows what was kept |
| `-browseTest FEmusic_history,FEmusic_home` | Asks YouTube Music for these pages once the player page is ready; the event log says how much each holds and names its shelves |
| `-searchTest <words>` | Searches the words, all kinds, once the page is ready; the event log says how many of each kind came back |
| `-wordsTest <words>` | Plays music for the words, as the field's mood row does, once the page is ready; read the `vibe`, `field` and `start` lines |
| `-signOutTest YES` | With `-freshStart` only (never the real session): signs out once the page is ready, to follow the sign-out in the event log |
| `-signIn YES` | Opens the sign-in panel once the page is ready, when signed out; with `-captureTo` the panel is written too (`tNNN-signin.png`) |
| `-ApplePersistenceIgnoreState YES` | macOS: skips the "restore windows?" prompt after a killed run |

The full list, with the stored settings, is in
[Settings.swift](../Sources/BSide/App/Settings.swift).

### The widget

`./scripts/install.sh` puts the app in `/Applications`; macOS registers its
widget extension when the app is first run from there. The widget then
appears under B-Side when editing widgets on the desktop or in Notification
Center. If it does not, register the extension by hand:

```bash
pluginkit -a /Applications/B-Side.app/Contents/PlugIns/BSideWidget.appex
```

The snapshots render the widget's views as `widget-*.png`, and the like
button's burst at three points with its tooltip as `like-*.png`.

### A bad network

`scripts/slowproxy.py` is an HTTP CONNECT proxy that makes the network slow
or broken on purpose, and `-proxy` sends everything through it:

```bash
scripts/slowproxy.py 8899 --latency 1.5 --rate 40 &
build/Build/Products/Release/B-Side.app/Contents/MacOS/B-Side -muted YES -scratch YES -proxy 127.0.0.1:8899 -play LM -captureTo /tmp/slow -captureAt 5,20,60
```

`--stall-after 30` stops all traffic after 30 s (the music waits for
data), `--refuse-after 30` refuses new connections after 30 s (the
connection is lost), `--fail-hosts googlevideo.com` lets the page load but
not the music, and a port nobody listens on is no network at all. The
captures show what the user would see; the event log has `buffering` and
`stall` lines.

## Files the app writes

| Path | Content |
|---|---|
| `~/Library/Application Support/B-Side/events.log` | Track changes, play and pause, ads, errors, crashes, and a heartbeat per minute |
| `~/Library/Application Support/B-Side/processes.tsv` | The processes that belong to the app, refreshed once a minute while it runs (every 5 s while Settings > Diagnostics is open) |
| Preferences, `com.anhile.bside` | Settings, the Vibe tiles, the last session |
| `~/Library/Caches/B-Side/Pictures` | Covers as they came from Google's image hosts, up to 150 MB, kept by the hosts' own cache headers. Safe to delete |
| WebKit's data store | The Google session: cookies and site data, as in a browser |

The event log is the first place to look when something fails. Each line is a
time, a kind and details, separated by tabs. A `STALLED` line means the
player claimed to be playing but its position did not move for a minute.

The bundle identifier is `com.anhile.bside`. WebKit keys the cookie store on
it, and the settings, the login item and the menu bar icon's place go by it
too, so it must not change: a new one signs every user out.

## Measuring memory

```bash
open build/Build/Products/Release/B-Side.app --args -play <playlist-id>
```

```bash
./scripts/measure.sh 30
```

```bash
./scripts/summarize.sh measurements/*.csv
```

`measure.sh` writes one row per process every 10 seconds:
`timestamp,variant,process,MB,total_MB,pid`.

- **MB** is `phys_footprint`, the number in Activity Monitor's Memory
  column. If `footprint` fails, the script falls back to RSS and warns,
  because RSS is not comparable.
- **Which processes count.** WebKit's helpers are started by launchd, so
  they are not children of the app. The app asks the kernel which processes
  it is responsible for and writes the list to `processes.tsv`; the script
  reads it.
- The `variant` column is always `D`: the approach that was kept. See
  [research/playback-approach.md](research/playback-approach.md).

Settings, Diagnostics shows the same numbers live. Do not attach Web
Inspector during a run.

## The server

The optional vibe server is a separate small project in
[server/](../server/), with its own [README](../server/README.md): how to run
it locally, deploy your own, and compare models. To point the app at a local
one:

```bash
build/Build/Products/Release/B-Side.app/Contents/MacOS/B-Side -muted YES -vibeServerURL http://localhost:3000 -makeVibe "rainy Sunday, slow jazz"
```
