# Plan: B-Side as one screen

Started 2026-12-23. A draft for the owner; nothing here is built. It
replaces the four pages of [DESIGN.md](../../DESIGN.md) once agreed, and
DESIGN.md is rewritten then, before any screen is.

## 1. The idea

Open B-Side, press Play, and the music fits. Not another Spotify: the
fewest functions, and the least time from launch to music that suits the
moment.

Decided by the owner on 2026-12-23:
- The direction: one screen, tuning in place of pages, one field for the rest.
- Black and white only. Covers too: dithered to two colours.
- No list of playlists: a playlist is found by its name in the field.

## 2. The screens

1. **Launch.** What B-Side would put on now, and why, in a few words:
   "Calm evening. Quiet electronic. Your usual on weekday evenings." One
   Play button. Under it two other guesses, and the field.
2. **Playing.** The cover, the title, the artist, a line of progress;
   Like, Pause, Next.
3. **Tune.** Three sliders: calm to drive, familiar to new, words to no
   words. The music changes from the next track; nothing stops. The
   speaker (AirPlay) is chosen here.
4. **The field** (Command-K, or just typing). Words make a vibe; a name
   finds a playlist, an artist or a song. Enter plays.

Added by the owner on 2026-12-23, after the first draft:
- **Simple outside, everything inside.** At rest the Playing screen shows
  only the cover, the title and the progress. The pointer over the window
  brings the controls, with Tune and More in the corners. More is one
  plain list: Speaker, Equalizer, Lyrics, Up next, Sleep timer, Add to
  playlist, Settings. Every row of it is also found by typing in the field.
- **The cover moves with the music**: the dithered picture lifts and
  twitches on the beat, so it reads as part of the idea, not as a picture.

Gone: the Vibe, Playlists and Explore pages, the mood tiles, the New Vibe
sheet, the Sound Output menu. Settings keep their window.

A draft of the four, at the window's size, is made by hand in HTML and
kept out of the repo (it uses covers from the owner's library). The real
mockups are SwiftUI snapshots, as DESIGN.md says.

## 3. Knowing what to put on

Checked on 2026-12-23, with `-browseTest`:
- **YouTube Music's history is empty** for the owner's account (2 KB, no
  rows), and its home page is not personal (New releases, All hits). So
  YouTube Music does not tell B-Side what the listener likes at a given
  hour. Why it is empty is not known: history may be paused in the
  account, or plays through B-Side may not be recorded.
- **B-Side's event log** has about 1,400 track starts on 22 days since
  2026-09-29, test runs among them. It is a debug log: no record of how
  long a track played, or of what was skipped.

So B-Side keeps its own memory, on the Mac only:
- For each track: when, for how long, skipped or played through, liked,
  and which guess or words it came from.
- A guess is made from that memory by the hour and the day of the week,
  then turned into artists and genres, as words are today (the vibe
  server, or the Mac's model).
- Before there is enough memory: Liked Music, the owner's playlists and
  saved vibes, and the hour.
- A quick Next counts against the guess; a Like and a full play count for
  it.

Not known until tried: how good the guesses are. The first step measures
that on the owner's own log before any screen is built.

### Step 1 result (2026-12-23)

Built: `ListeningMemory` (plays.jsonl: track, artist, when, seconds that
really sounded, how it ended, liked, what it played from) and `Guess`
(the artists that carried this part of such days; a listen counts by its
minutes, halves in weight every 30 days, a track passed over in its first
30 seconds counts against its artist).

The first run takes the old event log in: 740 listens of 30 seconds to 15
minutes, the first spike's test day left out. On the owner's log
(`-guessTest`):

| When | Listens | The guess |
|---|---|---|
| Weekday, day | 271 | Oxxxymiron, Thom Yorke, RÜFÜS DU SOL, Everlast, Eminem, Noisia |
| Weekday, evening | 168 | Liquicity, Maduk, Ruby Haunt, Loqiemean, Crazy Town |
| Weekend, day | 41 | Hooverphonic, SIAMES, Хаски, Kavinsky, Монеточка |
| Weekend, evening | 130 | Хаски, Tame Impala, ATL, Noize MC, Bonobo |
| Weekend, night | 103 | Хаски, ATL, Anacondaz, Boulevard Depo, Róisín Murphy |
| Mornings | under 30 | Too few: the guess falls back to everything listened to |

The parts of the day differ, so the hour does say something. Limits:
- Some of today's test runs are in it (Ruby Haunt, Fatboy Slim in the
  weekday evening); they fade as real listening is added.
- The counting was tried on a made-up hour (`-memoryTest`), not yet on a
  real evening of listening.
- A guess is a list of artists; the name ("Calm evening"), the reason
  and the queue made from it are the next steps.

### Hearing the music, for the cover and an equalizer (2026-12-23)

Tried: Web Audio in the player page (`createMediaElementSource` on the
player's element, into an analyser). The context runs, and the analyser
reads silence: WebKit does not hand this kind of stream to Web Audio. So
neither the beat nor an equalizer can be done inside the page.

What is left, none of it tried yet:
- **A Core Audio tap on B-Side's own sound** (macOS 14.4 and later). It
  can listen without changing the sound, which is enough for the beat.
  macOS asks the listener to allow audio capture, so it would be a
  setting, off until asked for. Nothing to hear locally while the sound
  goes to an AirPlay speaker, so no beat then.
- **Without it:** the cover moves by itself, slowly, not on the beat.
- **An equalizer** needs the tap too, plus muting the original and
  playing the changed sound from the app: a delay, more CPU, and no
  AirPlay while it is on. Costly; to decide after the screens are built.

## 4. Steps

1. **Memory.** Record plays as above. Try the guess on the existing log:
   does "what played at this hour" give something sensible?
2. **DESIGN.md**, rewritten: black and white, type, the dithered cover,
   the four screens and their states.
3. **Launch and Playing**, on the existing player and queue.
4. **Tune**: the three sliders, as a change to the vibe's reading.
5. **The field**, on the existing search and vibe code.
6. **Remove** the pages and what only they used.

### Steps 2 and 3 result (2026-12-23)

DESIGN.md has the look ("One screen"). Built next to the pages, behind
Settings, General, "One screen (preview)" (`-oneScreen YES`): Launch,
Playing and More, with the dithered, moving cover and the small motion.
Play turns the guess into songs as a vibe does (the first five artists
are searched) and plays one of their radios.

Checked: snapshots of every screen in both themes (`one-*.png`), and a
muted run where the guess for a Wednesday evening found 8 songs of 4
artists and played. Not checked by eye on a screen: the motion itself,
the pointer bringing the controls, the AirPlay list from More.

Not in it yet: Tune, the field (so no playlists or search), lyrics, Up
next, the name and reason from a model, Welcome and sign-in in the new
look, the menu bar and the widget.

### From opening to music (2026-12-24)

The user's verdict on the preview: close, but not yet something to start
and forget; the waits and in-between states are in the way. Measured in
his log: after Play, 2 s or more of searching the guess's artists, a
second to load the track, then seconds shown as "buffering".

The plan, agreed: all the work happens before the press, and the press
only lets the music go.

1. The guess is prepared ahead and kept on disk (`guess.json`). **Done.**
2. Its first track is loaded and held paused; Play un-pauses. **Done.**
3. Launch and Playing become one screen: the ready track's cover and
   title are there before the press. Waits show only past 0.3 s.
4. One rule for Play: paused under 30 minutes ago, the same track goes
   on; longer, a new guess for the hour.
5. Music without the window: the Play key, the menu bar icon and Raycast
   start the same guess; launch at login.
6. Two quick skips in a row change the direction, not just the song.
7. The log says how long music took (`start`). **Done.**

Open for the user: music starting by itself when the app opens (proposed
as a setting, off by default), and the 30 minutes.

Results of 1, 2 and 7, in muted test copies:

| | From Play to music |
|---|---|
| Track made ready | 0.51 s, six runs alike |
| Songs known, track not loaded | not measured yet |
| Nothing ready (search first) | 2.8 s |

- The songs on disk make the track ready about 2 s after launch; with no
  copy on disk the search takes 2 s more.
- The half second that is left is WebKit starting a paused element in a
  page that is not on screen: `video.play()` called directly takes the
  same.
- A held track is started without sound and paused when it first moves.
  The first version turned the sound back on right after pausing, and in
  one run of four the pause did not hold: the track played on, muted only
  by the test. Now the sound stays off until Play and every movement of
  the media pauses it again; four runs in a row held at 0.00 s.
- "Buffering" after each track start was mostly the app not hearing that
  the player had started: the page now reports every change of the
  player's state at once, and the lines are gone from the test runs.
- Not checked: with sound, "Continue" after a guess took the last
  session's place, a held track across "free memory when paused", ads.

Steps 3 and 4 (2026-12-24, the user confirmed 1 and 2 work with sound):

- There is one screen. A track that waits for Play is on the playing
  screen already, with its cover and title, from the moment the window
  opens: one of the songs kept on disk is shown before the page is
  there, and the page loads that same song. Over it, a line says why
  ("Thursday morning · your usual"); it goes when the music starts.
- Paused, the Play disc lies on the cover, on a ring of paper; a click
  anywhere on the cover plays or pauses. The row under the progress line
  keeps Pause only while music plays.
- The launch screen with the statement stays for when there is no track
  at all: no listening yet, or the first search still running.
- Stopped under 30 minutes ago (`Tuning.sameTrackMinutes`), a relaunch
  comes back to that track, loaded and held where it stopped. Longer,
  the guess takes its place, and so it does after 30 minutes of pause in
  a running app. The track it replaced is "Continue: …" in More, next to
  "What fits now" and "Liked Music".
- Muted runs: guess shown at launch and held a second later, Play to
  music 0.26 to 0.76 s; a kept session restored and held, 0.51 s; songs
  known but nothing held, 0.93 s.
- Not checked: a session restored at a later position and in a playlist,
  the 30-minute timer in a running app, "Continue" from More, and all of
  it with sound.

Steps 5 and 6 (2026-12-24):

- With one screen on, a start in the menu bar (at login, or
  `-startHidden`) loads the page and holds a track too, so the Play key,
  the menu bar's Play, the widget and Raycast's Play/Pause start music
  as fast as the window does. The old look still waits for the first
  Play before it loads anything. "Open at login" was already in
  Settings.
- The guess is looked at again every five minutes while nothing plays,
  window or no window, so a track held since the morning is not what
  the evening's Play starts.
- `bside://now` plays what fits the hour, anew. Not in the Raycast
  extension yet: that waits for its Store review.
- Settings, Appearance, "Play when B-Side opens" (off by default, shown
  with one screen on): the held track starts by itself when the app is
  opened by hand, never at login.
- Next on a track of the guess in its first 30 seconds counts as "not
  this". Twice in a row, the guess turns: a song of an artist not passed
  over yet starts, with its own radio.
- Muted runs: a menu-bar start held a track 2 s after launch and stayed
  silent with "Play when B-Side opens" on; opened by hand with it on,
  music 2 s after launch; two Nexts 4 s apart on Maduk turned to
  Oxxxymiron, music 0.84 s later.
- Not checked: `bside://now` (not sent to the user's running player),
  the five-minute check across a change of hour, the Play key itself.

The field (2026-12-24):

- Find on the playing screen, or ⌘K, opens one line to type in. Empty,
  it lists the listener's own playlists, What fits now and Liked Music.
  Typed into, it shows own playlists by name, YouTube Music's search
  (songs, artists, albums, playlists; asked when the typing rests for
  0.35 s), the actions whose names match, and last "Music for “words”",
  which reads the words as a vibe's are and plays what it finds.
- Return plays the marked row (the first, unless the arrows moved it);
  pressed while the search is out, it waits for the answer. Esc goes back.
- An artist plays as one of their songs with its radio after it.
- Seen in snapshots only. Not run live: typing, the search rows, the
  arrows, an artist, words for a mood.

The symbols next to words (heart, pause, arrows) were text characters
from whatever font had them, each with its own weight and height, and
Pause was set larger than its neighbours; the user pointed it out. They
are SF Symbols now, at the capitals' size and a step heavier, and all
three words of the row are one size.

Tune and the rest of More (2026-12-24):

- **Tune** (More, Tune): three lines of three stops each, calm to drive,
  familiar to new, words to no words. "Play this" reads the hour's usual
  artists again with the leanings as words ("calm, slow, quiet
  instrumental music close to …"; familiar and new are the reader's
  known/new mix), finds the songs and plays them. With nothing leaned it
  is the guess itself. One muted run, calm + new + no words: the Mac's
  model named Arca, Hammock and two that search did not confirm; Hammock
  played 8.2 s after it was asked for. That is the slow path on purpose:
  a reading and a search. Each use is one reading by the vibe server
  when that is on (10 a month per Mac today), by the Mac's model otherwise.
- **Lyrics**: the words in the body face, the line being sung in the
  row's bold; the text follows it, a click on a line seeks there.
- **Up next**: the queue as rows; a row jumps to its track.
- **Sleep timer**: its row steps Off, 15, 30, 60 minutes and shows what
  is left; at the end the music pauses.
- Seen in snapshots: Tune and More. Not run live: Lyrics, Up next, the
  sleep timer, dragging a stop.
- Still missing from the plan: the equalizer (needs a system audio tap
  and a permission; the user's call), Add to playlist, Welcome and
  sign-in in the new look, removing the old pages.

First screens and Add to playlist (2026-12-24):

- With one screen on, the wait for the player page ("Hello." / "Welcome
  back." / "Not connected.", Try again) and the signed-out screen ("One
  button. Your music.", Sign in with Google, Continue as a guest) are in
  ink on paper too. The sign-in itself is still Google's page in its panel.
- More, Add to playlist: the listener's own playlists; a row adds the
  track that plays and then says Added.
- Seen in snapshots: sign-in and welcome. Not run live: either of them
  (the user is signed in), Add to playlist.
- Left: the equalizer (the user's call), and removing the old pages,
  which also means the one-screen look becoming the default.

The default (2026-12-24, the user's decision): B-Side opens in the
one-screen look. "One screen" in Settings, off, and "The old window" in
More bring the pages back; they stay for one release. A muted run with
no flag held a track a second after launch; `-oneScreen NO` held none;
the old pages' snapshots still draw the old pages.

## 5. Open questions

- Is the first guess read on the server (10 a month for each Mac today)
  or on the Mac? Guesses at every launch would need a larger limit.
- The menu bar, the widget and the Raycast extension: all should have the
  same one Play.
- Whether 0.4.0 goes out first, with what is done, or waits for this.
