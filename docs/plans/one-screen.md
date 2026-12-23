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

## 4. Steps

1. **Memory.** Record plays as above. Try the guess on the existing log:
   does "what played at this hour" give something sensible?
2. **DESIGN.md**, rewritten: black and white, type, the dithered cover,
   the four screens and their states.
3. **Launch and Playing**, on the existing player and queue.
4. **Tune**: the three sliders, as a change to the vibe's reading.
5. **The field**, on the existing search and vibe code.
6. **Remove** the pages and what only they used.

## 5. Open questions

- Is the first guess read on the server (10 a month for each Mac today)
  or on the Mac? Guesses at every launch would need a larger limit.
- The menu bar, the widget and the Raycast extension: all should have the
  same one Play.
- Whether 0.4.0 goes out first, with what is done, or waits for this.
