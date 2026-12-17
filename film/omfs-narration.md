# "OMFS on Mac and iPhone Duo": narration

Voice-over in the same voice as `duo-narration.md`: the original designed voice "archeus film narrator" in ElevenLabs
(eleven_v4), voiced on the Creator plan, which includes a commercial licence. Two takes per line; the chosen take goes
through `voice-prep.py` (silence trimmed, 75 Hz high-pass, 2:1 compression, -18 LUFS, 48 kHz mono) and is saved as
narration-omfs/line-NN.wav. The voice speaks to what is on screen; the suite's name, archeus, is never spoken. The same lines,
with these times, are the film's captions: `dist/client/assets/omfs-duo.vtt`. The film's own captions stay on screen; the
voice runs alongside them. `stage-score.swift` takes the folder as its third argument and ducks the music under the voice.

| Starts at (s) | Over | Line |
|------|------|------|
| 0.6 | The "Meet OMFS" card (line-14) | Meet OMFS, built for surgical training. |
| 4.9 | Record a lecture | Record a lecture on your Mac. |
| 7.7 | The live transcript | Every word appears as it's spoken, beside the slide you're on. |
| 14.3 | Slides drafted from the lecture | Then it drafts slides from the lecture, ready to add to your deck. |
| 19.5 | The slide taught aloud | It teaches each one out loud, the figure right beside it. |
| 25.4 | Search across units | Search every slide, in every unit. |
| 31.4 | Pull back; the open Duo comes in | And it all comes with you. |
| 35.4 | Sync; the recordings copied | Sync over your Wi-Fi, and your recordings come across too. |
| 44.7 | The lecture plays | Play the lecture back on your iPhone, the transcript following along. |
| 55.3 | Timefold: the phone lies flat, opens, the days scroll by (line-11) | Timefold lays out every slide you've studied, day by day. |
| 60.2 | The cards turn over to the questions (line-12) | Hold and slide, and they turn over to the questions you asked. |
| 64.3 | The calendar; a month turns like a page (line-13) | Or leaf back through the months. |
| 67.6 | Both; it folds, the lid closes (line-09) | On your Mac, and in your pocket. |
| 73.45 | The wall: the twelve units, then everything (line-15) | Twelve units, from anatomy to reconstruction. And everything you need to learn them. |
| 83.2 | End card (line-10) | OMFS. On iPhone and Mac. |

The film starts at the Mac with a lecture being recorded (the Deck Tutor film starts on the phone).

Picture: `stage.swift` (omfs), from the Mac recordings and iPhone Duo screenshots in film/recorder/stage/. The Timefold
shots come from the iPhone app's own Timefold, recorded on the iPhone Duo simulator with its made-up demo history and a film
deck whose card pictures are Wikimedia Commons images (credited, with their licences, in the film's transcript on the site). Rebuild everything
with `film/recorder/stage/build.sh omfs`.
