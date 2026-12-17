# "OMFS on Mac and iPhone Duo": narration

Voice-over in the same voice as `duo-narration.md`: the original designed voice "archeus film narrator" in ElevenLabs
(eleven_v4), voiced on the Creator plan, which includes a commercial licence. Two takes per line; the chosen take goes
through `voice-prep.py` (silence trimmed, 75 Hz high-pass, 2:1 compression, -18 LUFS, 48 kHz mono) and is saved as
narration-omfs/line-NN.wav. The voice speaks to what is on screen; the suite's name, archeus, is never spoken. The same lines,
with these times, are the film's captions: `dist/client/assets/omfs-duo.vtt`. The film's own captions stay on screen; the
voice runs alongside them. `stage-score.swift` takes the folder as its third argument and ducks the music under the voice.

| Starts at (s) | Over | Line |
|------|------|------|
| 0.8 | Search across units | Search every slide, in every unit. |
| 5.5 | The slide taught aloud | It teaches each one out loud, the figure right beside it. |
| 11.2 | Record a lecture | Record a lecture on your Mac. |
| 14.3 | The live transcript | Every word appears as it's spoken, beside the slide you're on. |
| 20.9 | Slides drafted from the lecture | Then it drafts slides from the lecture, ready to add to your deck. |
| 27.0 | Pull back; the open Duo comes in | And it all comes with you. |
| 31.0 | Sync; the recordings copied | Sync over your Wi-Fi, and your recordings come across too. |
| 40.3 | The lecture plays | Play the lecture back on your iPhone, the transcript following along. |
| 50.9 | Timefold: the phone lies flat, opens, the days scroll by (line-11) | Timefold lays out every slide you've studied, day by day. |
| 55.8 | The cards turn over to the questions (line-12) | Hold and slide, and they turn over to the questions you asked. |
| 59.9 | The calendar; a month turns like a page (line-13) | Or leaf back through the months. |
| 63.2 | Both; it folds, the lid closes (line-09) | On your Mac, and in your pocket. |
| 69.4 | End card (line-10) | OMFS. On iPhone and Mac. |

Picture: `stage.swift` (omfs), from the Mac recordings and iPhone Duo screenshots in film/recorder/stage/. The Timefold
shots come from the iPhone app's own Timefold, recorded on the iPhone Duo simulator with its made-up demo history and a film
deck whose card pictures are Wikimedia Commons images (credited, with their licences, in the film's transcript on the site). Rebuild everything
with `film/recorder/stage/build.sh omfs`.
