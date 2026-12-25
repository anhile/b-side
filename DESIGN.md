# B-Side design

The single source of truth for how B-Side looks and behaves. Read all of it
before building or changing any screen. A new colour, size or component is
added here first, then to the theme, then used.

Status: approved on 2026-09-30, with three decisions by the owner: two pages
with dots, a 320 by 440 window, a cream background.

Decided on 2026-09-30: three pages, Vibe, Playlists and Now Playing. Vibe
becomes a customisable set of mood tiles in two columns, each tile a playlist,
Liked Music shuffled, or a track's radio; the player has its own Now Playing
page, the third dot; Vibe and Playlists carry a one-line strip with the
current track while music plays; starting music does not switch the page.
On 2026-10-01 a fourth page, Explore, was added: search, with the same strip.
No iPod wheel.

Mockups are made in SwiftUI, not Figma: `-snapshot` renders every page in its
states, light and dark, into `design/audit/`. Figma keeps the moodboard and
Foundations only. Screen specs live in [design/SCREENS.md](design/SCREENS.md).

Done: everything below, including glass (`Design/Glass.swift`). Pages change
by the icons and the keyboard only, with a fade; there is no swipe between
them, and nothing slides sideways. The one swipe is back, in the old
window: two fingers to the right on an artist, an album or a playlist do
what its Back button does, with the same fade (decided on 2026-12-21).

Moodboard and Foundations: Figma file "B-Side — Design",
https://www.figma.com/design/jfKJfjHaDpDJle4Dj64MzM

## One screen (the default since 2026-12-24)

The owner asked for a change at the root: the fewest functions, the least
time from launch to fitting music, and a look of its own. The plan and what
is built are in [docs/plans/one-screen.md](docs/plans/one-screen.md). It is
what B-Side opens in; the old window with its pages is still there behind
Settings, General, "One screen" (off) and More, "The old window", for one
release, and then goes, and the rest of this file is rewritten around the
new look. Where this section and a later one disagree about the one-screen
look, this section holds.

**Character.** Binary. Ink on paper and nothing between: no greys, no
glass, no shadow, no colour, not even the cover's. Dark theme: white on
black; light theme: black on white. Emphasis comes from size, weight and
inversion (a pressed row turns ink).

**Type** (`Theme.Mono`). SF Pro heavy for what B-Side says (the statement
54, a track's title 24), SF Pro for a sentence (15), SF Mono medium in
capitals for small labels, times and the words that are buttons (11.5).
Tight tracking on the heavy sizes, wide on the capitals.

**The screens.**
- **One screen for the music.** The window opens on a track: the one
  B-Side would put on now, or the last one if it stopped under half an
  hour ago. The cover, the title, the artist and the progress line; at
  rest nothing else.
- **A track that waits.** While nothing plays, the Play disc lies on the
  cover, on a ring of paper, and a line of capitals over the cover says
  why this track ("Thursday morning · your usual") when the guess put it
  there. Play lets it go: the disc shrinks away, the line fades, the
  cover starts to move. Nothing else on the screen changes. A click
  anywhere on the cover plays or pauses.
- **The grid.** Everything hangs on one left edge and ends on one right
  edge, the page's margin: the cover, the lines of text, the progress
  line, the words at the bottom, and Find and More, which sit in the
  window's bar on the traffic lights' line. The cover takes the whole
  width; in a window too short for that it is smaller and keeps to the
  left edge.
- **Under the cover.** A line of capitals says where the music comes
  from (the guess and why, a playlist, a radio); its room is kept when
  it has nothing to say. Then the title, the artist, the progress line
  (2, and 4 as far as the track has played), the words.
- **Controls.** Find and More are always in the bar. The pointer over
  the window brings Like, Pause and Next at the bottom; they stay while
  paused (Pause gives its place to the disc), and leave a moment after
  the pointer. Their room is kept, so nothing moves when they come.
- **Launch.** Only when there is no track at all (nothing listened to
  yet, or the first search still runs): the day and the time, the
  statement ("Wednesday evening.") with why under it, one Play disc, and
  Liked Music under a rule.
- **More.** One plain list, a rule between rows: a name on the left, what
  it is set to (or an arrow) on the right. Everything that is not the
  music lives here (the speaker, what fits now, the track the guess
  replaced, Liked Music, Settings), and each row will also be found by
  typing in the field.
- **The field** (Find, or ⌘K). One line to type in, in the title's face,
  and rows under it as in More: own playlists, what search found, the
  actions, and "Music for “words”" last. The row Return would play is
  inverted; the arrows move it. The rows of the last answer stay until
  the next one comes, so typing does not make them come and go. What
  YouTube Music puts first (an artist, when the words mean one) is first. A cross at the field's end, and Esc,
  empty the field; Esc in an empty field goes back.
  While a search is out, three dots run in the cross's place.
  The list scrolls with the mark, and starts from the top for new words.
  Words that describe a moment ("music for…", five words or more) put
  "Music for “words”" first, so Return plays the mood, not a song that
  happens to be named so.
- **More** takes the same keys: the arrows mark a row, Return opens it,
  Esc goes back. No row is marked until an arrow is pressed.
- **The icon** (since 2026-12-24) is in the same two colours: a black
  field, the white band of the record's sleeve across it, and a white
  dot, the record's label. A stroke and a full stop, as the author's own
  mark is. Drawn in `icons/AppIcon.svg`; every size is rendered from it.
  The palette of the old window below was taken from the icon before it.
- **Under the track**, with the pointer over the window or the music
  paused: Like at the left margin; Previous, Play or Pause and Next
  together in the middle, a size larger; Lyrics, Up next and Speaker at
  the right margin. Symbols alone, each named by its tooltip. Lyrics and
  Up next opened here go back here, not to More.
- **Symbols** next to words are SF Symbols in `Theme.Mono.glyph`: the
  capitals' size, bold, so their strokes weigh what the letters' do.
  Never a text character (♥, →, ❚❚): each comes from another font.
- **Tune.** Three lines, each with a word at either end (Calm, Drive)
  and three stops; a square of ink sits on one. Under them one sentence
  says what the stops add up to, then the row "Play this".
- **Lyrics** and **Up next** open from More with the way back on the
  left and their name on the right. In Lyrics the line being sung is
  bold, the rest regular: weight, not grey, tells them apart.

**The cover** (`DitheredCover`). The picture is reduced to 164 by 164 dots,
black or white, by Atkinson dithering, and shown with hard edges at any
size. It is never quite still, so it reads as part of the player and not
as a picture:
- it breathes: 6 of 255 lighter and darker, over 16 seconds;
- every 5.5 seconds a band of 10 to 32 rows slides aside by two dots and
  back, over 1.6 seconds;
- a new cover comes out of the dark in 0.7 seconds;
- when B-Side can hear the beat (not built), each beat lifts it by 11, every
  fourth by 20, rising in a ninth of a beat and fading slowly.
It stands still while nothing plays, in a hidden window, and with Reduce
Motion. The cover is always as wide as the page: the title keeps to one
line, and the window is never shorter than the bar, the cover and what
stands under it need, so it grows taller as it is dragged wider. A cover of flat greys or fine patterns stands too: lit a little
more, over 28% of its dots would change places, and that is flicker, not
breath (a photograph moves 8 to 20%). The numbers are in `Tuning`.

**Small motion.** Each is short and quiet; none delays a click; with
Reduce Motion they are fades or nothing.
- Launch: the lines rise 10 points and fade in, one 0.07 s after another.
- Play: grows by 4% under the pointer, dips by 6% when pressed and springs
  back; while the music is being found, three dots run in place of the
  triangle.
- A word button: a rule draws itself under it from the left under the
  pointer; it dips when pressed.
- A row: its arrow or value moves 4 points right under the pointer; pressed,
  the row inverts and its text steps in.
- Playing: the controls fade in and rise 4 points; a new title fades over
  the old one.
- Screens change by a fade, as everywhere in B-Side. Nothing slides sideways.

## Positioning

B-Side is a native macOS music player, not a web page in a frame. It is small,
starts fast, stays out of the way, and uses about a third of the memory of
other YouTube Music clients. The web view that plays the music is never seen.

Everything visible is SwiftUI and AppKit: system controls, system text, system
materials. If a control exists in macOS, B-Side uses it and does not redraw it.

## Product character

Warm, quiet, tactile, confident, light.

It should feel like a record sleeve on a desk: one object, flat colour, a clear
shape, nothing blinking. It must never feel like a streaming storefront, a
dashboard, or a browser tab.

References: the app icon and the owner's moodboard (vinyl and CD player
concepts, an iPod-like control wheel). They set a direction, not a layout:

- A record shows through somewhere, quietly. It is decoration for the content,
  never a control.
- Controls may echo an old iPod: round, few, flat.
- Disc graphics (vinyl, CD) are the only custom drawing in the app.

What is not taken from the moodboard: soft shadows under cards, oversized
corner radii, phone layouts. Those read as web or iOS, not as a Mac app.

## Principles

1. **One thing per screen.** Each page has one job and one primary action.
2. **Content is the hero, chrome recedes.** Artwork and track names carry the
   screen. Controls are small and sit on the glass layer.
3. **The accent is scarce.** Orange marks the playing track, the active
   element and progress. It is never a button fill or a background.
4. **Native first.** System behaviour wins over a custom idea: menus, keyboard
   shortcuts, Settings, light and dark, accessibility settings.
5. **Light in every sense.** No feature may add a permanent cost in memory.
   Images are loaded at the size shown and released when off screen.
6. **Remove before adding.** Hierarchy is fixed by muting or deleting, not by
   making something louder.

## Colour

Taken from the app icon: the orange field, the cream sleeve, the black vinyl.
Two themes, named after them. The theme follows the system appearance,
unless Settings, Appearance sets Light or Dark for the whole app.

| Token | Sleeve (light) | Vinyl (dark) | Use |
|---|---|---|---|
| `bg` | `#FBF4E6` | `#151514` | Window background |
| `surface` | `#F8EBD3` | `#2E2E2D` | Row hover, artwork placeholder, grouped areas |
| `text` | `#151514` | `#F8EBD3` | Primary text and icons |
| `text-muted` | `#66635E` | `#A9A090` | Secondary text: artist, counts, time |
| `border` | `#D6D0C4` | `#393733` | Hairline separators, decorative only |
| `control-border` | `#88847D` | `#868074` | Outline of an interactive control |
| `accent` | `#FD6512` | `#FD6512` | Small shapes: indicator, current dot, progress |
| `accent-text` | `#B23A08` | `#FD6512` | Accent-coloured text and small icons |
| `accent-on` | `#151514` | `#151514` | Text on an accent shape, such as a record label |
| `record` | `#151514` | `#2E2E2D` | The vinyl disc of the `Record` graphic |
| `record-groove` | `#F8EBD3` at 18% | `#F8EBD3` at 18% | Grooves on the disc |
| `shadow` | black at 25% | black at 25% | The one shadow, under large artwork |
| `danger` | system red | system red | Errors |
| `success` | system green | system green | Confirmations |

Measured contrast:

| Pair | Sleeve | Vinyl | Needed |
|---|---|---|---|
| `text` on `bg` | 16.7:1 | 15.5:1 | 4.5:1 |
| `text-muted` on `bg` | 5.5:1 | 7.1:1 | 4.5:1 |
| `accent-text` on `bg` | 5.5:1 | 6.1:1 | 4.5:1 |
| `accent-on` on `accent` | 6.1:1 | 6.1:1 | 4.5:1 |
| `control-border` on `bg` | 3.4:1 | 4.7:1 | 3:1 |

Rules:

- `accent` on `bg` is only 2.7:1 in Sleeve. It is for shapes. Orange text in
  the light theme uses `accent-text`.
- White or cream on `accent` fails (3.0:1 and 2.5:1). What sits on orange is
  always `accent-on`, as on the icon.
- Where the accent is allowed: the playing track's indicator, the current
  page icon, the progress bar's filled part, the volume slider's filled part
  (fainter the lower the volume, from 30% opacity at mute to full at 100%),
  the label of the record graphic.
- The accent is never a button fill, a row background or a window area.
- No gradients, except the Vibe tiles (below). No second accent colour.
- One exception, decided 2026-09-30: while Now Playing shows, the window's
  background carries the artwork's own colour at 38% over `bg` (saturation-
  weighted mean, kept between 40% and 80% brightness so text stays readable).
  It fades out when the page changes. Content colour, not a design colour.
- Third exception, decided 2026-10-01: each Vibe tile is a gradient of its
  own colour from `VibePalette` (eight, picked in the tile's editor, or
  from the tile's id), light corner top right, deep corner bottom left
  under white text (4.5:1 or more), with a glass edge and a soft shadow
  of its own colour. The tiles are the page's content, so they may be loud.
  The strip names the playing vibe under the track in the same colour (the
  deep one on light glass, the light one on dark); a playlist or album is
  named in `accent-text`.
- Second exception, decided 2026-10-01: Explore's search kinds (Songs,
  Albums, Artists, Playlists) mark the chosen one with an `accent` capsule
  and white semibold text (the owner's choice over `accent-on`, knowing it
  is 3.0:1), and the search field's focus ring is `accent`, 2 pt.

## Typography

SF Pro at the sizes of the macOS text styles. No custom fonts. The sizes
are written out, not taken from the text styles, so the Large size can
multiply them (see Size below); at Compact they equal the text styles.

| Role | Text style | Size on macOS | Weight | Use |
|---|---|---|---|---|
| display | `.largeTitle` | 26 | bold | The Vibe page headline, nothing else |
| title | `.title3` | 15 | semibold | Track title, page title |
| body | `.body` | 13 | regular | List rows, settings |
| label | `.callout` | 12 | medium | Buttons, field labels |
| caption | `.subheadline` | 11 | regular | Artist, counts, time, status |

- Three weights: regular, medium or semibold, bold.
- Time and numbers that change use monospaced digits.
- Titles are one line and truncate at the tail. The full text is in a tooltip.

## Spacing

Scale: 4, 8, 12, 16, 24, 32. No other values.

- Window padding: 16.
- Inside a group: 4 or 8. Between groups: 16 or 24. Space inside a group is
  always smaller than the space around it.
- List row height: 44, with 8 between artwork and text.

## Size

Settings, Appearance offers two sizes: **Compact** (the values in this
document) and **Large**, for reading at a distance or with low vision.
Large multiplies every type size, spacing, radius and component size by
1.3, and the window with them (416 by 572). Colours, opacities, ratios and
timings stay. `Theme.scale` carries the factor; nothing else changes, so
every screen works at both sizes without its own layout. The system's own
parts (title bar, traffic lights, Settings, menus) keep the system's size.

## Shape and depth

| Token | Value | Use |
|---|---|---|
| `radius-sleeve` | 3 | The large artwork on Now Playing: a record sleeve is near-square |
| `radius-s` | 6 | Row hover, small artwork |
| `radius-m` | 12 | Large artwork, grouped areas |
| `radius-full` | capsule or circle | Buttons, the page icons' capsule |

Three levels of depth:

1. **Content**: `bg`. Flat.
2. **Surface**: `surface` fill. Flat, no shadow, no border.
3. **Glass**: floating controls only. See Liquid Glass below.

The only shadow in the app is under large artwork. Borders separate; they
never box things in.

## Liquid Glass

Available from macOS 26. B-Side supports macOS 14 and later, so every glass
element has a fallback.

| | macOS 26 and later | macOS 14 and 15 |
|---|---|---|
| Floating controls | `glassEffect`, `.buttonStyle(.glass)` | `.regularMaterial` in the same shape |
| Primary button | `.glassProminent` tinted `text` | `text` fill, glyph in `bg` |
| System controls | Adopt glass on their own | System look |
| Bars from edge to edge (the top bar, a page's bar under it) | `barGlass(joined:)`: `glassEffect` in a `Rectangle` | `.regularMaterial` |

Bars from edge to edge meet each other, and glass lights every edge: two
rims where they meet read as a one-pixel gap. Where two bars meet, each
bar's glass runs on past that edge and is cut at the bar's frame, so
neither rim shows (the top bar does this only over Playlists and Explore).
Two other fixes are ruled out:
- The material: under the title bar it washes out the page icons.
- One `GlassEffectContainer` around the window with `glassEffectUnion`: on
  macOS 27 SwiftUI then loops forever gathering key views when the search
  field takes focus, and the window hangs (2026-10-01).

- Glass is for the control layer: page icons, transport controls, the speaker
  button. Content is never glass.
- No glass on glass. Controls that sit together share one container.
- With Reduce Transparency on, glass becomes `surface` with `control-border`.

## Motion

- Feedback (press, hover): 150 ms.
- Page change, and opening an album, an artist or a playlist and going back:
  the old view goes at once, the new one fades in over 150 ms. No slides:
  a view that moves sideways says "there is more beside this", and the
  pages are sections, not a deck. The swipe back fades the same way when it
  counts; nothing follows the finger.
- One easing: the system spring, no bounce.
- One deliberate moment: the record. It turns while music plays (4 s a turn),
  stops like a turntable on pause (runs on, rolls back) and slides into the
  sleeve; on play it slides out and turns on from where it stopped.
- Continuous motion (the record, the scrolling title) runs on Core Animation,
  never as a SwiftUI animation: a SwiftUI animation redraws the view graph
  every frame and cost a third of a core. Measured on 2026-09-30.
- With Reduce Motion on, pages cross-fade and nothing slides.

## Icons

SF Symbols only. No custom glyphs, no emoji. The record graphic is artwork,
not an icon.

- Filled variants for transport controls: `play.fill`, `pause.fill`,
  `forward.fill`, `backward.fill`.
- `gearshape` for settings, `shuffle`, `heart.fill`, `music.note.list`.
- Symbol weight matches the text next to it. Hierarchical rendering.
- Every icon-only button has an accessibility label and a tooltip.

## Window behaviour

**Main window: a compact player, not a document window.**

- Size 320 by 440 points at Compact, 416 by 572 at Large. Not resizable by
  dragging.
- Hidden title bar. The traffic lights stay. The window drags by the empty
  strip at the top.
- Four pages, Now Playing, Vibe, Playlists and Explore, side by side. No
  sidebar, no `NavigationSplitView`, no toolbar: the window is too small for
  them, and four destinations do not need a sidebar.
- Closing the window does not stop the music. The Dock icon reopens it.
- The window remembers its position.

**Page navigation**

| Input | Action |
|---|---|
| Click a page icon at the top right | That page |
| Command-1, Command-2, Command-3 | Now Playing, Vibe, Playlists |
| View menu | The same two commands |
| Two-finger swipe right on an artist, an album or a playlist | Back, as its Back button; never another page. Only while "Swipe between pages" in System Settings, Trackpad, uses two fingers |

The page icons (waves, a list with play, a record) are not a standard macOS
control, so they are built as real buttons in the glass bar at the top
right: fixed slots that never move, a `surface` pill sliding under the
current one, the page's name to the left of the group;
a 28 by 24 click area each, the accent on the current one, a name after 1.5 s
under the pointer, a label for VoiceOver, keyboard focus.

**Settings window: standard macOS.**

- The SwiftUI `Settings` scene, opened by Command-comma and the app menu. The
  gear button in the main window's bottom right corner opens the same window.
- Tabs: Account (sign in, sign out), Playback (audio only, Now Playing),
  Diagnostics (memory by process, event log, unload when paused).
- Standard `Form` with grouped style. No custom controls.

If B-Side ever gets a full library window, `NavigationSplitView` with a sidebar
and toolbar belongs there. It is out of scope now.

## macOS rules

- Every action is in the menu bar with a shortcut: Command-Right and
  Command-Left for next and previous. Space plays and pauses while the main
  window is in front and no text field has focus; it is not a menu shortcut,
  because a menu shortcut would take Space from every text field.
- Media keys and the system Now Playing widget always work.
- Light and dark follow the system, unless Settings, Appearance sets one.
- Respect Reduce Motion, Reduce Transparency and Increase Contrast.
- B-Side's orange is the app's accent colour (decided 2026-10-01): system
  controls in Settings and sheets take it while the system accent is
  Multicolor; a chosen system accent still wins. Each setting has a small
  icon on a VibePalette gradient. The Settings window is titled "B-Side
  Settings" on every tab; General ends with About and the version.
- Full keyboard access: every control is reachable with Tab and has a visible
  focus ring.
- Hover shows what is clickable, and everything clickable in the main
  window shows the pointing hand. A row's play button appears under the
  pointer (always on the playing row); the row itself still opens or plays.
- Errors say what happened and what to do, in the place where it happened.

## Screens

Short descriptions for scope. Each gets a full spec before it is built.

| Screen | Job | Primary action |
|---|---|---|
| Vibe | Start music for a mood with one click | Play the chosen mood tile. Liked Music, shuffled, is one of the tiles |
| Playlists | Pick one of my playlists | Play the chosen playlist |
| Now Playing | See and control what plays | Play or pause |
| Explore | Find something on YouTube Music and play it | Type in the search field; click a result to play it |
| Settings | Account, playback options, diagnostics | None |

Vibe is a grid of tiles in two columns, and the set of tiles is the user's
to change. Now Playing carries the large artwork, title, artist, progress,
volume and the transport controls.

## Components

The closed set. A screen is composed from these and nothing else.

| Component | Variants | Use |
|---|---|---|
| `PlayButton` | hero | The Vibe page. One per screen. Filled with `text`, never orange |
| `LyricsView` | timed, plain | Now Playing, in the artwork's place. Timed: `title` lines, the current one in `text`, the others `text-muted`, kept in the middle; a click seeks. Plain: `body`, selectable |
| `FilledButton` | standard, compact | Capsule filled with `text`. Compact (24 high, small glyph) goes in a page bar |
| `Record` | vinyl, disc | Decoration behind or beside artwork. Custom drawing |
| `TransportButton` | previous, play or pause, next | Now Playing area |
| `IconButton` | glass | Settings gear, shuffle |
| `PageTabs` | | Top right of the main window |
| `MarqueeText` | | The strip's title when it does not fit. Custom |
| `PlaylistRow` | default, playing | Playlists page |
| `Artwork` | small 36, large 160 | Rows, Now Playing. One download per picture, shared with the background colour; when it fails after a retry, the placeholder shows, never the previous track's picture |
| `MoodTile` | default, playing | Vibe grid. Its own gradient; rises under the pointer; the playing one has a ring in its own colour, just outside it |
| `NowPlaying` | page | The Now Playing page |
| `ProgressBar` | | Now Playing area. Custom: a light accent fill, full accent under the pointer, a thin tick where a click would go and its time above it |
| `EmptyState` | signed out, no playlists, error, search | Any page. The search one has faint notes rising behind it in lanes that never cross, clear of the text (`text` at 12%, still with Reduce Motion) |
| `SegmentPicker` | | Explore's search kinds. Equal widths, always shown; one pill slides between them |
| `Skeleton` | row | Playlists while loading |
| `Chip` | example, part | New Vibe. Custom: a capsule outline in `controlBorder`, caption text. An example fills the words; a part (tag, artist, mood) carries its symbol and an x that leaves it out |
| `FlowLayout` | | Chips in rows that wrap, as words. Custom layout |

## Do and don't

| Do | Don't |
|---|---|
| Use tokens from the theme file | Write a colour, font size or spacing number in a screen |
| Put `accent-on` on orange | Put white or cream text on orange |
| Use `accent-text` for orange text in the light theme | Use `accent` for text on `bg` |
| Build every state: loading, empty, error, long title | Build only the ideal state |
| Use a system control when one exists | Redraw a toggle, slider or menu |
| Give every icon button a label and a tooltip | Rely on the icon alone |
| Keep one primary button per screen | Add a second filled button |
| Use orange for the playing track, the active element, progress | Fill a button or an area with orange |
| Mark custom drawing in the mockup with a note | Draw a system control by hand |
| Load artwork at the size shown | Keep full-size images in memory |

## Mockups

- Screens are 320 by 440, each in Sleeve and Vinyl.
- Every key screen has four states: empty, loading, playing, error.
- System controls come from Apple's macOS 26 UI kit. Nothing that exists in
  the kit is drawn by hand.
- Whatever needs custom SwiftUI layout carries a note in the mockup. So far:
  `PageDots`, `Record`.
- The Figma plan allows three pages and one variable mode. Flows share a page
  with States, and the dark theme is a second variable collection.

## Enforcement

- Colours live in the asset catalog (`Assets.xcassets/Colors`) as colour sets
  with light and dark values. Everything else, and the colour names, lives in
  `Sources/BSide/Design/Theme.swift`.
- Screens import tokens and components only. Settings keeps the system look
  and is exempt.
- `scripts/check-design.sh` fails on raw colours, text styles, spacing and
  sizes in `Sources/BSide/Views`. It runs before every design review. A line
  that must break a rule carries `// tokens-ok` and a reason.
- Review: `open B-Side.app --args -snapshot <folder> -ApplePersistenceIgnoreState YES`
  writes every page and state as PNG, light and dark; the critique is written
  from those files before any fix.
