# "Deck Tutor on Mac and iPhone Duo": narration

Voice-over in the same voice as `duo-narration.md`: the original designed voice "archeus film narrator" in ElevenLabs
(eleven_v4), voiced on the Creator plan, which includes a commercial licence. Two takes per line; the chosen take goes
through `voice-prep.py` (silence trimmed, 75 Hz high-pass, 2:1 compression, -18 LUFS, 48 kHz mono) and is saved as
narration-dt/line-NN.wav. The voice speaks to what is on screen; the suite's name, archeus, is never spoken. The same lines,
with these times, are the film's captions: `dist/client/assets/deck-tutor-duo.vtt`. The film's own captions stay on screen; the
voice runs alongside them. `stage-score.swift` takes the folder as its third argument and ducks the music under the voice.

| Starts at (s) | Over | Line |
|------|------|------|
| 0.8 | Search, results and preview | Search every slide in your deck, and land on the one you need. |
| 5.5 | The slide taught aloud | It teaches each slide out loud, one line at a time. |
| 11.8 | Recall | Recall asks it back, then brings it round again when it's due. |
| 16.5 | Ink on the figure | Mark up any figure, right where it matters. |
| 22.4 | Pull back; the Duo comes in | Then take it with you. |
| 26.0 | Sync on the cover screen | Press Sync, and your study moves over from your Mac, on your own Wi-Fi. |
| 33.0 | It opens on the same ink | Open it up, and your ink is right where you left it. |
| 38.0 | Today | Today shows exactly where to pick up. |
| 43.4 | Both; it folds, the lid closes | On your Mac, and in your pocket. |
| 49.6 | End card | Deck Tutor. On iPhone and Mac. |

Picture: `stage.swift` (dt), from the Mac recordings and iPhone Duo screenshots in film/recorder/stage/. Rebuild everything
with `film/recorder/stage/build.sh dt`.
