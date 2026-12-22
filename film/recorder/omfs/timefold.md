# Timefold shots in the OMFS film

`stage.swift` (omfs, 47.1 to 68.3 s) puts recorded takes of the iPhone app's own Timefold on the Duo.
Each take is a run of 30 fps frames in the film's phone assets folder (`<assets>/phone/`), named `<take>-000.jpg` on:

| Take | Frames | From | What it shows |
|------|--------|------|---------------|
| `tf-months` | 0 to 185 | 186 cover screenshots, one a film frame | The folded month drum turning from January up to December; the last frame stays on the cover as the phone lies down |
| `tf-scroll` | 0 to 150 | `drive5.mov`, every 5th frame from 320 | The day cascade, swiped from 12.17 and coasting to 11.29 at its own speed (moving in frames 4 to 120) |
| `tf-flip` | 0 to 135 | `drive6.mov`, every 3rd frame (1129 to 1150, then 1210 on) | Hold and slide: the cards turn over one by one to Questions (frames 24 to 68), at 0.6x |
| `tf-book` | 0 to 94 | `book2.mov`, every 2nd frame from 475, then ramping to every 5th | The December calendar; the page turns back to November at 0.4x (frames 31 to 50), then real time as the month pill slides to Nov (60 to 68). The film plays it from frame 24, a take frame a film frame. In frames 0 to 35 December 3 has the app's plain colored cell in place of its picture, which showed a child's face |

Recorded on the app's Timefold as of commit a8c801e (the switch's lens that follows the finger, one starfield, the
tracing light on the scenes, the cleaner closed drum).

## The months, a frame at a time

`tf-months` isn't a recording: a film-only driver in the throwaway build (`-FilmMonths <folder>`, on the app at 90783e1)
puts the app's own drum exactly where it belongs at each film frame, waits for it to draw, and that frame is
screenshotted. So every film frame is a new picture at full sharpness, with nothing blended or repeated.
`months/plan.py <frames.json>` writes the places: 11 months in 5.5 s, `11 (1 - (6u^2 - 8u^3 + 3u^4))`, quick off the mark
(3.6 months a second at most) with a long soft landing, and the month's title swapped with the app's own timing. The driver
reads `frames.json`, poses the frame number in `want` and writes it to `have` when drawn; `-FilmDay 2026-12-17` pins the
made-up history's date, and the sky's clock steps with the frames. The month cards got Wikimedia Commons pictures the same
way as the days'.

## Why slow motion

The simulator draws about 20 new frames a second, so a take recorded at normal speed stutters, and the cascade only moves
when a touch event arrives, so a scripted finger made it lurch. The takes are recorded with the app's clock slowed five
times and a finger driven once per screen refresh; taking every 5th recorded frame gives real time at a smooth 30 fps,
every 3rd 0.6x, every 2nd 0.4x. Everything on screen runs on the same slowed clock, so it all stays in step.

## How they were recorded

- A throwaway clone of the iOS repo at the Timefold commit, built for the iPhone Duo simulator (Debug), never committed.
  Film-only changes in it:
  - `-FilmDeckDir <folder>` makes DeckStore read a film deck instead of the Mac's own; `-FilmDumpDemo <path>` writes the
    demo history out, to see which slides it picks.
  - `TimefoldFilm.swift`: `-FilmSlow <n>` slows the app's clock n times. In every Timefold file `CACurrentMediaTime()`,
    display-link and touch timestamps, TimelineView dates and SwiftUI animations go through it (`TFFilm.now`,
    `TFFilm.media`, `TFFilm.ref`, `TFFilm.a`).
  - `-FilmScroll "delay,cards,seconds"` swipes the cascade with a finger moved once per screen refresh, step by step from
    where the wheel is, then lets go at the swipe's speed; `-FilmFlip "delay,seconds"` holds and slides the switch the
    same way. Both run on the slowed clock.
- Launch arguments: `-TimefoldDemo YES -ArcheusDoorOpen YES -ArcheusOpen timefold -TimefoldHoldHintSeen YES
  -FilmDeckDir <deck>`, plus `-FilmSlow 5 -FilmScroll "3.0,4,3.6" -FilmFlip "9.0,1.8"` for the scroll and flip, and
  `-FilmSlow 5 -TimefoldBook YES` and a tap on Nov in the month bar for the calendar. The app remembers which side was up:
  tap Slides before a take. The demo history is made up, seeded and dated from today.
- In `drive6.mov` the flip starts, falls back flat and starts again; frames 1151 to 1209 are left out (the frames either
  side match).
- The film deck is the OMFS tutor deck's text with its own pictures removed. The slides the demo shows got a Wikimedia
  Commons picture that matches the slide (checked by eye; Gray's Anatomy plates where no photo fit). The files, pages,
  licences and authors are credited in the film's transcript on the site (`dist/client/index.html`, the OMFS film).
- `xcrun simctl io <capture sim> recordVideo --display=primary-1` for the open screen and `--display=primary` for the cover.
  The recordings are rotated; ffmpeg turns them upright (2852x2006), and they are scaled to the inner screen's 2853x2007:

```bash
ffmpeg -i drive5.mov -vf "fps=30,select='gte(n\,320)*not(mod(n-320\,5))',scale=2853:2007:flags=lanczos" \
  -fps_mode passthrough -frames:v 151 -q:v 2 -start_number 0 phone/tf-scroll-%03d.jpg
```

The film uses only frames 0 to 19 of the scroll (the next card has a face), over 3.4 s, so it is played from
`tf-fine-000` to `-190`: the same twenty with nine in-between pictures to each step, made in pieces of five steps and
numbered on (piece k starts at frame k). Without them the days move six times a second, and it stutters:

```bash
ffmpeg -framerate 30 -start_number <k> -i phone/tf-scroll-%03d.jpg -frames:v 51 -q:v 2 -start_number 0 \
  -vf "select='lt(n,7)',minterpolate=fps=300:mi_mode=mci:mc_mode=aobmc:me_mode=bidir:me=epzs:vsbmc=1:scd=none" p<k>-%03d.jpg
```

## The Duo

The phone is drawn to Apple's published size (164.6 x 117.8 x 5.2 mm open, 84.1 x 117.8 x 11.3 mm folded) at the
screens' 460 ppi: each half is 1490.5 x 2133 px and 94 px thick, the inner screen 2853 x 2007 sits 64 px in, the cover
screen 1398 x 2034 sits 50 px from the hinge side and 49 px from the top. The screen shapes are Apple's own masks from
the simulator's device type. The body is solid: a titanium band round each half, black glass to the edge with a polished
chamfer, the halves turning about a round spine.

The finish is Night Sky, the same as the Residency film's Duo (its art, `mock-outer.png`): a deep navy titanium (#1a222f)
that goes pale blue (#8cabd4) where the edge turns to the light. Each band is flat in the middle and rounds over into the
glass and into the back, drawn as seven strips each lit by its own normal; the edge mirrors what it faces (the softbox
overhead, the dark floor below), so it reads as one rounded rail and not a stack of plates. The buttons from the art stand
off the half that folds: two on its top edge, one long one on its free side. Under the phone is a soft pool of light on
an unseen floor, with its shadow (a wide soft one and a tight contact one), so it sits on something instead of floating;
the glass carries a faint reflection of the softbox that slides as the camera moves.

## The sounds

The sounds under them (`stage-score.swift`, omfs) follow the takes: a soft tick as each day passes the marker (frames 13,
30, 41, 53, 65, 77, 89, 100 and 113 of `tf-scroll`) and as each card turns over (frames 25 to 67 of `tf-flip`), air and a
soft thump as the page turns and lands (frames 31 to 48 of `tf-book`).

## The MacBook Pro and the ending

The film's Mac is the whole machine, drawn in `stage.swift` (`macSolid`): a 14-inch MacBook Pro in Space Gray to Apple's
tech specs, 312.6 x 221.2 x 15.5 mm (lid 5 mm, base 10.5 mm), its 3024 x 1964 display at 254 ppi being the 302.4 x 196.4
mm screen the recordings are shown on. The world is 15 px a mm, and the Duo is drawn at the same scale (0.828 of its own
460 ppi), so the two stand at their true sizes. The lid has the display in black glass to a thin aluminium lip, the
notch (186 x 32 pt) and the display's rounded top corners, and the hinge strip below the glass; the base has the black
keyboard well with the 14-inch's ANSI layout (a full-height function row with Touch ID, half-height arrows), the speaker
grilles either side, and the 131 x 81 mm trackpad. The lid's back carries the polished Apple logo (the system font's U+F8FF glyph, about 27 mm tall), and the menu bar opens with the Apple menu. Both sit on one desk with their own soft shadows.

In the close shots of the Duo (7 and 9) it stands on the desk to the MacBook's right. The ending (68.3 to 73.7 s) is
both, from above and in front: the Duo lying beside the MacBook, still playing the lecture, folds shut
to its cover, then the lid comes down (71.5 to 73.3), the screen going dark as it nears the keys, on the score's two
clicks. The Duo is drawn over the Mac by where it stands (in front of the Mac's screen), not by the depth of the two
middles, which in the close, turned playback shot had put the Mac over the phone's left half.
