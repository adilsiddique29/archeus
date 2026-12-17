# "Deck Tutor on Mac and iPhone Duo": narration

Voice-over in the same voice as `duo-narration.md`: the original designed voice "archeus film narrator" in ElevenLabs
(eleven_v4), voiced on the Creator plan, which includes a commercial licence. Two takes per line; the chosen take goes
through `voice-prep.py` (silence trimmed, 75 Hz high-pass, 2:1 compression, -18 LUFS, 48 kHz mono) and is saved as
narration-dt/line-NN.wav. The voice speaks to what is on screen; the suite's name, archeus, is never spoken. The same lines,
with these times, are the film's captions: `dist/client/assets/deck-tutor-duo.vtt`. The film's own captions stay on screen; the
voice runs alongside them. `stage-score.swift` takes the folder as its third argument and ducks the music under the voice.

| Starts at (s) | Over | Line |
|------|------|------|
| 0.6 | The "Meet Deck Tutor" card (line-11) | Meet Deck Tutor, your study partner for boards. |
| 5.3 | Today on the folded Duo; it opens (line-08) | Today shows exactly where to pick up. |
| 11.1 | The slide taught aloud, on the Mac | It teaches each slide out loud, one line at a time. |
| 17.4 | Recall | Recall asks it back, then brings it round again when it's due. |
| 22 | Ink on the figure | Mark up any figure, right where it matters. |
| 26.6 | Sync on the cover screen | Press Sync, and your study moves over from your Mac, on your own Wi-Fi. |
| 33.4 | It opens on the same ink | Open it up, and your ink is right where you left it. |
| 38.8 | Both on the desk; the Duo folds, the Mac stays open | On your Mac, and in your pocket. |
| 44.85 | The wall of features (line-12) | Teach, recall, ask, mark up. Everything you need for boards, in one place. |
| 52.7 | End card | Deck Tutor. On iPhone and Mac. |

The film starts on the phone and stays at the desk with the Mac open (the OMFS film starts at the Mac and ends with the
lid closing); line-01 (search) and line-05 ("Then take it with you.") are no longer used.

Picture: `stage.swift` (dt), from the Mac recordings and iPhone Duo screenshots in film/recorder/stage/. Rebuild everything
with `film/recorder/stage/build.sh dt`.
