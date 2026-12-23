# Screen specs

Confirmed by the owner on 2026-09-30. One spec per screen, written before the
screen is built; the critique in each design pass is checked against it.

Shared: three pages side by side, page icons in a capsule at the bottom, the
strip with the current track above them. The page's name stands after the
window buttons, in the text colour, where a window has its title; the icons
at the other end are the buttons (since 2026-10-02). No gear: Settings are in the menu
bar and under Command-comma. Starting music never switches the page.
The window starts at 432 by 600, is never smaller than 320 by 440, and
drags to any size up to twice that (since 2026-10-03); the pages fill it,
and `wide-*.png` show them at 560 by 640. Text and controls keep their size; Medium and Large in Settings
make them 15% and 30% bigger, and the window's least size with them.

## Screen: Now Playing

- User's job here: "see what plays and control it"
- Primary action: Play or Pause
- Secondary actions: Next, Previous, seek, volume (speaker opens a popover)
- Attention order: 1) artwork 160 with the record showing from behind on the
  right 2) title and artist 3) progress 4) transport
- The artwork's colour ends just under the artwork (since 2026-10-03;
  before, half way to the title), and the title sits as far below that
  edge as the artist is above the progress line: 24 each. Before, 17 and 24,
  and the title read as stuck to the colour. In a bigger window the
  artwork grows as far as the width lets it, and the room left goes
  around it; Up Next and the lyrics get the whole of that room.
- The time shown over the bar under the pointer reaches up to the artist's
  name, so it stands on a glass capsule.
- Title and artist start at the left edge, in line with the progress bar; a
  long title scrolls. What can be done with the track comes after them:
  Like, then the track's menu ("…"). Both are muted and without glass, so
  they weigh the same (since 2026-10-02; before, Up Next and Like stood on
  the two sides of a centred title, which squeezed it and put an unrelated
  pair in balance).
- Like: a heart, always in view; orange and filled once liked. Not on the
  artwork's hover, which keeps Lyrics and Repeat. Hidden during an ad.
  A like bounces the heart and sends out a thin ring and six small
  hearts (0.7 s); taking it back only empties the heart; with Reduce
  Motion, only the colour changes. Its tooltip, over the heart here and
  in the strip, says "Like ⌘L" or "Remove Like ⌘L".
- Along the bottom of the page, a glass line (32) with what plays from
  where, in the label role, the kind first ("Vibe: Focus", "Playlist:
  Night drive", "Album: …", "Artist: …", "Radio: <track>"), as the strip
  has it under the track on the other pages: a vibe in its colour, the
  rest in the accent (since 2026-10-03). The glass carries a wash of that
  colour, 14% under the hairline of it (25%) above and fading to nothing
  at the window's edge, so the line belongs to what plays and does not
  sit on the page as a slab. A click goes to the source: the Vibe page, the
  playlist's tracks, the album's or the artist's page; a radio has no
  page. At its other end, muted, the device the sound goes to when it is
  not the Mac's own speakers ("AirPods Pro"), so headphones left on are
  no mystery. The line shows while either is there
- Up Next: a list button in a glass circle at the end of the transport row,
  mirroring the speaker at its start; both open something. It
  puts what plays next in the artwork's place (as Lyrics do; one of the two
  at a time) and is orange while the list shows. A click on a track jumps to
  it; its menu is a track's menu plus Remove from Up Next. "Up Next" stands
  in the glass bar the list pages have under the title bar, and the rows run
  under it (since 2026-10-03; before, a caption inside the list); at the
  bar's end, under the page's tab, an x closes the list. The next 30
  tracks; "Nothing after this track." when there are none.
- Since 2026-10-31 the rows of Up Next drag into another order, as the
  Playlists rows do (a lifted copy under the pointer, the others making
  room); the queue takes the new order when the drag ends. A row's menu
  has Move Up and Move Down above Remove from Up Next. A click still
  plays the row
- Waiting for data: "Buffering…" in the artist's place after 1.5 s of
  waiting (not at the usual moment a track starts), and the time stands
  still; the strip says it under the track too. Since 2026-10-03: before,
  the clock ran on and the page looked as if it played
- While a track or list is being asked for, the page shows it loading
  ("Loading…", the artwork's placeholder) rather than "Nothing playing"
- Since 2026-10-29 the line under the title names the wait: "Loading…"
  while a track is asked for (also while the page itself still loads),
  "Buffering…" while it plays, "Waiting for the connection…" offline.
  Since 2026-10-31 no word for loading or buffering: a light runs along
  the progress line (accent) and across the strip's cover (white), 1.4 s a
  pass; with Reduce Motion they breathe instead. Only "Waiting for the
  connection…" stays, in the artist's place. Until
  the track's title comes, the title line names what starts ("Liked
  Music"). After 30 s still loading: the problem line "This could not be
  played. Check the connection and try again." in the strip's place, the
  track kept; when the connection comes back, failed lists and pages load
  again and that line goes
- The track from last time: Next and Previous work on it too; its list is
  loaded and the next (previous) track plays. Something that no longer
  exists (a playlist deleted on the web) gives "Nothing playing" with the
  reason in the footer, and is not brought back at the next launch
- Ad: "Advertisement", and under it "Music back in 0:12", counted down
  each second; in a run of ads all but the last say "Ad 1 of 2 · 0:12".
  The same line is under "Advertisement" in the strip. Without a time from
  the player, the ad's own title, as before.
- The artwork of a video. A song's cover is square. A video's picture is
  wide, and comes in two kinds: a cover in the middle with a colour or a
  blur beside it, which is cut out and shown as the cover; and a real wide
  picture, shown whole across the square over a blurred, darkened copy of
  itself (since 2026-10-03; filling the square cut a fifth off each side,
  and the words on it). Small artwork in rows and the strip still fills
- Sound Output, in the "…" menu: the Mac's outputs with the one in use
  checked; choosing one changes the system's output, as the Sound menu
  does. Under them "AirPlay Speakers…" opens the system's list of AirPlay
  speakers at the "…" button; only B-Side's sound goes there, and the
  bottom line says "AirPlay" (since 2026-12-23). Then "Connect a Bluetooth Device…", the one place that makes
  macOS ask about Bluetooth (since 2026-10-03; before, the menu opening
  asked, once the setting was on); after that, the paired speakers and
  headphones that are not connected, as "Connect <name>": the device is
  connected and gets the sound
- What we removed or deferred: shuffle toggle, dragging tracks in Up Next
- At launch: the track that played last, paused where it stopped (as Music
  and Spotify do); Play goes on from there, in the same playlist or vibe.
  "Nothing playing" only before the first track ever, and after signing out
- States: nothing playing (record alone, "Nothing playing", Play Vibe) /
  loading ("Loading…") / ad ("Advertisement", seek disabled) / long title (one
  line, tail truncation, tooltip) / no artwork (surface placeholder with a
  note) / signed out / player failed
- Entry and exit: third dot, Command-3, the strip on the other pages; leaves
  by the tabs or the keyboard

Status: passed the rubric on 2026-09-30, iteration 2 (design/audit).

## Menu: a track

One menu wherever a track is listed or plays (a playlist's track, a search
result, an album's track, the strip, Now Playing's "…"), added 2026-10-02:

- Like or Remove Like; not in Now Playing's "…", which has the heart next
  to it (Command-L stays in the Playback menu)
- Add to Playlist (a submenu, checked where the track already is)
- what only that place offers: Remove from Playlist in an own playlist;
  Lyrics, Up Next and Repeat on Now Playing (no Lyrics item for a track
  without lyrics)
- Play Next: right after the track that plays
- Start Radio: the track, then its radio
- Go to Artist, Go to Album (left out when YouTube Music does not link them)
- Copy Link

A list knows a track's like as of when it was loaded; likes set in B-Side
since then win.

Every item of this menu, and of a tile's menu, has its symbol before the
title.

Rows of tracks (a playlist's, an album's, a search's, Up Next) end the same
way: the track's length, or the orange speaker on the one that plays.

## Screen: Vibe

- User's job here: "start music for how I feel right now, in one click"
- Primary action: click a tile. A click on the tile that plays does
  nothing (since 2026-10-03; before, it started again from the top)
- Under a tile's name: what it plays. For a vibe made from words, what it
  was heard as ("slow jazz, rainy"), or "From words" for a tile made before
  that was kept; never the words themselves, and never the name again
- Secondary actions: add a tile (the "+" tile at the end); edit and remove in
  a tile's context menu; drag a tile to another's place: the tile follows
  the pointer at once, a little larger, the others make room as it passes,
  and it glides into its place when let go (also Move Earlier and Move
  Later in the menu). Our own gesture since 2026-10-03: the system's drag
  and drop started late and moved in jumps. It does not scroll the page;
  for a place out of view there is the menu
- Attention order: 1) the grid of tiles 2) the playing tile, marked with the
  accent 3) the strip
- What we removed or deferred: the big Play button, the "Vibe" headline;
  YouTube Music's own moods as a tile source
- Tiles: two columns at the least window width, 138 by 96, growing with
  the window until a third column fits; `surface`, radius 12; name in the title
  role, source in the caption role. Sources: a playlist (in order or
  shuffled; Liked Music is one of them), a track's radio. Default: one
  tile, "Liked, shuffled"
- States: signed out / playlists loading (skeleton tiles) / all tiles removed
  (one "Add a mood" tile) / error / long name (two lines, then truncation)
- Entry and exit: first dot, Command-1, the page the app opens on

Status: passed the rubric on 2026-09-30, iteration 2. Tiles are saved in
UserDefaults as JSON (`moods`); the editor is a sheet with system controls.
The playing tile shows an orange speaker in place of its source icon.

## Sheet: New Vibe (from words)

Approved by the owner 2026-10-01 and built: the "+" tile opens it, Edit…
on a tile made from words opens it again with the words. Generation is
`VibeMaker.swift`; mockups are `newvibe-*` in design/audit.
Research: [docs/research/vibe-from-prompt.md](../docs/research/vibe-from-prompt.md).

- User's job here: "describe how I feel in my own words and get music that
  fits, without picking a playlist"
- Primary action: Make, then Add Vibe
- Secondary actions: an example chip fills the words; Try It plays the first
  songs; a chip's x leaves that part out; Back returns to the words; "A
  playlist or a track's radio…" opens the editor it replaced. Three example
  chips, on one line (since 2026-10-03; four took three lines)
- Attention order: 1) the words field 2) the example chips 3) Make. In the
  preview: 1) the tile as it will look 2) Vocals and Artists 3) "Heard as"
  4) the first songs in one line
- Steps, in one sheet:
  - Describe: a field of three to five lines, a line on what happens, four
    example chips, and "Or play what you have": a row with a chevron to the
    other kinds of tile (a row, not a link, since 2026-10-02). With the
    server on, a line under the words: "7 of 10 vibes left this month."
  - Preview's top (since 2026-10-02): the tile with Try It beside it, then
    Name as a row of its own above Vocals and Artists
  - Making: the words in quotes, three stages with a check, a spinner or an
    empty circle (reading the words, finding artists on YouTube Music,
    picking the first songs). Only Cancel
  - Preview: the real `MoodTile` with the name and colour chosen for it,
    the name field and Try It beside it; Vocals (vocals or not / with / no
    vocals) and Artists (artists I know / known and new / only new) as
    system menus; "Heard as" chips (tags, artists; YouTube Music moods when
    no model was used); "Starts with …, then more like them."
- What we removed or deferred: a full list of the first songs (one line is
  enough to judge, and the sheet must fit the window); steering while it
  plays ("calmer", "more like this") goes to Now Playing later
- States: empty words (Make disabled) / making / preview / preview without
  Apple Intelligence (a note, moods as chips) / nothing found (the words
  stay, a note under them) / no network (as nothing found, with the reason)
- Tile: symbol `text.bubble`; under the name what it was heard as, never the words
- Entry and exit: the "+" tile; Edit… on a tile made from words. Leaves by
  Cancel, Escape or Add Vibe

## Screen: Playlists

- User's job here: "find my playlist and play it"
- Primary action: click a row
- Secondary actions: a new playlist ("+"). No refresh button: the list is
  asked for again whenever the page comes into view, at most twice a minute
- The rows can be dragged into the user's own order (since 2026-10-03), as
  the vibe tiles can: a copy of the row follows the pointer while the
  others make room. YouTube Music has no order of its own to keep, so the
  order lives in B-Side; playlists it has not seen yet go first, as the
  library lists them. Liked Music stays first and does not move
- A row's context menu: Play; Rename… and Delete… on the user's own
  playlists (both change the YouTube Music library; Delete asks first);
  Move Up and Move Down for the keyboard. Rename shares the New Playlist
  sheet, with the name filled in
- Attention order: 1) rows with artwork 36 and the name 2) the playing row
  with the accent indicator 3) the strip
- A row under the pointer, and the one that plays, stands on glass (since
  2026-10-03; before, a flat `surface` fill): the one highlight the rows
  share with the controls. With Reduce Transparency, `surface` outlined.
  The same shape under every row in the app (tracks, Explore, Up Next),
  with 4 of air between two rows, so the shapes of neighbours do not touch.
  The row that plays keeps it, whatever the list: a playlist's track, a
  song or an album in Explore
- The playlist that plays: its name in the accent, the row filled as under
  the pointer, and at its end the speaker with moving waves (still when
  paused), as on a vibe's tile and a track's row. Under the pointer the
  speaker gives way to Pause or Play (since 2026-10-03; before, the row
  kept a Pause button, which read as a control, not as "this plays"). The
  same on an album's or a playlist's row in Explore
- States: signed out / loading (skeleton rows) / error with Try Again / no
  playlists (Liked Music only) / 200 playlists (scrolls) / long name (one
  line, truncation)
- Entry and exit: second dot, Command-2

Status: passed the rubric on 2026-09-30, iteration 1. Liked Music uses the
`Record` graphic at 36 in place of artwork; rows are plain views (not
buttons, so a drag can start) with a glass hover shape, no separators;
a `Skeleton` list while loading.

## Strip (Vibe and Playlists, while music plays)

Artwork 24, "Title — Artist" in the caption role, Pause or Play, Next. In a
strip 400 or wider (the window dragged out), Previous comes before them and
Like after (since 2026-10-03): the three transport buttons stand together
with no gap, Like 16 apart and muted, as it is not one of them. Command-L
likes from anywhere. The line opens Now Playing. When something
failed, the panel shows the message instead.

Under the track, what it plays from, the kind first ("Vibe: Focus",
"Playlist: Night drive", "Album: …", "Artist: …", "Radio: <track>" after
Start Radio in a track's menu, since 2026-10-03): a vibe's name in the
vibe's colour, the rest in the accent. A track played on its own has no
such line.

A glass panel of its own (radius m), 8 inside the window edges, floating over
the bottom of the page: the lists run under it and keep its height as scroll
margin, so the last row can scroll clear. Changed 2026-09-30: it used to sit
flat on the background and read as part of the page. Vibe and Playlists also
gained air under the title bar (16 and 12).

## Widget (the desktop and Notification Center)

- User's job here: "see what plays and pause or skip it without the window"
- Small: the artwork fills the square, a dark gradient at the bottom, the
  title (two lines) and artist in white on it, Play or Pause at the right.
  Medium: artwork 116 on the left; on the right the source in the accent
  with its symbol, the title (15 semibold, two lines), the artist in
  secondary, and Previous, Play or Pause, Next along the bottom.
- Nothing playing, or B-Side not running: a disc, the words, and a Play
  Vibe button in the accent; the button starts the app when it is not
  running.
- System text colours and the system widget background (`fill.tertiary`),
  the app's orange from the shared asset catalog: a widget is the system's
  surface, not the app's. A click anywhere opens B-Side on Now Playing.
- Redrawn a second after a track, play or pause change. The track's
  position is not shown: a widget cannot count seconds.

Status: built 2026-10-03; the views are rendered by the snapshots
(`widget-*.png`), the widget itself was not seen on a desktop by Claude.

## The screens without music (Welcome, Sign in, Nothing playing)

Since 2026-10-29 one layout (StageLayout): a stage of one height (the
record at 160 with a sleeve's rise above it), the title in the display
role, two lines in body size (room for two always), the actions in a space
of one height (a wide filled button, a quiet one in body size under it;
empty while there are none), and a note at the bottom. In a short window
the note goes, then the stage shrinks to 80%. Behind the record, three
sleeves in the Vibe colours (RecordWithSleeves): folded on Welcome, fanned
out on Sign in (playlists, vibes, a heart) and on Nothing playing (the
first three Vibe tiles, the one Play Vibe plays behind; three colours even
when two tiles share one). So one screen hands over to the next with the
record in place and the sleeves coming out.

## Sign in (signed out, not a guest)

- Since 2026-10-29 a carousel on the stage, as the website's tour: Your
  music (the fanned sleeves), Vibes (four tiles), Now Playing (a sleeve
  with the record half out, turning), Lyrics (five lines, the sung one in
  semibold, moving on), Explore (the search field and three results), Out
  of the way (the menu bar and its menu). The title and lines change with
  it; Sign In… and Continue as Guest stay. Five seconds each, not while the
  pointer rests on the stage; dots under the stage go to any one. Reduce
  Motion: a cross-fade instead of a slide. Snapshots: signin-slide-N

- User's job here: sign in, or go on as a guest
- Primary action: Sign In… (filled); Continue as Guest under it, quiet
- Attention order: 1) the record 2) "Your music" 3) Sign In…
- Laid out as Welcome and "Nothing playing": the record at 160, the title
  in the display role, a caption line under it (since 2026-10-08; before,
  a small person icon and a title over an outline button, which read as an
  error page and jumped from the record when Welcome handed over). Continue
  as Guest says in its tooltip what a guest can do (search and radios, no
  library); a line for it at the bottom did not fit the least window
- Since 2026-10-29 (SignInScreen): behind the record three sleeves in the
  Vibe colours fan out after a beat, turned like records leaned in a crate:
  Violet with the playlists glyph on the left, Ember with a heart
  behind, Lagoon with the vibe glyph on the right; a wash of Ember from the
  top, under the title bar too (the bar's glass is off while a screen
  covers the pages). With Reduce Motion the sleeves are simply there.
  The picture and the words are one block in the middle: "Your music" in
  the display role, two lines in body size ("Your playlists, likes and
  mixes / from YouTube Music, in one small player."), Sign In… as a wide
  filled button (220, body semibold), Continue as Guest in body size; at
  the bottom, a lock and "You sign in on Google's own page; B-Side never
  sees the password." when the window has the height (not in the least)
- Since 2026-10-29 one screen over the whole window, the page icons and
  the strip hidden, as Welcome (before, the same screen on every page, with
  Explore's search and the Playlists bar live around it)

## Sign-in panel (Google's page)

- User's job here: sign in to Google, or give up
- Primary action: Google's own; Cancel (outline, also Esc and Command-W)
  closes the panel and returns to the player
- Attention order: 1) Google's form 2) "Sign in to YouTube Music" 3) the
  host with a lock ("accounts.google.com"), so it is plain where the
  password goes
- Laid out as a 480×680 panel over the player window's top, centred on
  it: a bar of B-Side's own in place of the title bar (the record, turning
  while a page loads; the title; the host; Cancel), a hairline, and the
  page under it. Since 2026-10-29; before, a bare 1000×720 browser window
  titled "Sign in to YouTube Music". Google's pages load their images,
  fonts and styles (the player page blocks them)
- Entry and exit: Sign In… on the sign-in screen, in Settings or in the
  menu; it closes by itself when Google returns to YouTube Music
- Not the default browser: playback needs the session in the app's own
  web view, and a browser's cookies cannot reach it

## Welcome (while the player page loads)

- User's job here: none; wait a moment
- Primary action: none, nothing to press
- Attention order: 1) the turning record 2) "Welcome back" ("Hello" before
  the first sign-in) 3) "Getting the player ready"
- States: shown while nothing plays and the page is asleep (after a start in
  the menu bar) or starting; replaced by the pages with a cross-fade. After
  6 s the line reads "Taking longer than usual…"; after 15 s "Still not
  ready. Check the connection." with Try Again where "Nothing
  playing" has its buttons. With Reduce Motion a small spinner stands there
  until then, since the record does not turn
- Failed (no connection at the start, since 2026-10-29): "Not connected",
  the reason ("YouTube Music could not be loaded. Check the connection and
  try again.") and Try Again, over the whole window instead of a small
  error on each page; it tries again by itself when the connection returns
- Entry and exit: covers all pages; the page icons and the strip are
  hidden. It ends when the page reports ready

Status: built 2026-09-30. Laid out like "Nothing playing", with the buttons'
height kept empty, so the record and the title stay put when it hands over.

## Settings

Since 2026-10-31 three tabs, by what they are about (before, six: some
held one setting):
- General: Account (one row for every state: the record or the avatar,
  what it is, one button; the note on the password), Appearance (Theme;
  Text and buttons: Small, Medium, Large), Startup (Open at login), About
- Playback: Sound (Audio only), Controls (Media keys and Control Center,
  Notification when a track starts, Track name in the menu bar), Memory
  (Unload the player when paused), Vibes (read new vibes on the B-Side
  server; its address and status)
- Diagnostics: memory by process, the event log
No field takes the focus when a tab opens.

## Empty states and page headers (since 2026-10-31)

- Every "nothing to show" (EmptyState) is built on StageLayout, as
  Welcome, Sign in and Nothing playing are: a picture on the stage, the
  title in the display role, two lines, a wide button and a quiet one.
  The picture is the record with the account's sleeves where an account
  would fill the page (Playlists as a guest: "Your playlists"), a symbol
  in a soft accent circle (Search, Empty), or in a plain one for a
  problem ("Not loaded", "Search failed", "Not connected").
- Explore's artist, album and playlist pages head in the colour of their
  artwork (HeaderWash, the colour Now Playing takes, ArtworkTint): from
  the top of the window, under the bar, fading out below the header. The
  kind in small capitals ("ARTIST", "ALBUM") over the name; an artist's
  photo at 128 with a light ring and the artwork's shadow, the name in the
  display role.

## Explore's search (since 2026-10-31)

- Before a search: the stage of the screens without music, the record
  with sleeves for songs, artists and albums, "Search", two lines, and
  chips of words to start from (Jazz, Lo-fi beats, Synthwave, Hip-hop,
  Indie rock, Classical); a click searches for them. The floating notes
  are gone: they crossed the picture.
- The bar: the field at the large control size; the kinds All, Songs,
  Albums, Artists, Playlists, All first and chosen at first (YouTube
  Music's own mix, no filter; each row says its kind). The kinds sit on a
  soft track, the current one a raised pill in the page's colour.
