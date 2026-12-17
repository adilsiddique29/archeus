# "Deck Tutor on Mac and iPhone Duo": narration

Voice-over in the same voice as `duo-narration.md`: the original designed voice "archeus film narrator" in ElevenLabs
(eleven_v4), voiced on the Creator plan, which includes a commercial licence. Two takes per line; the chosen take goes
through `voice-prep.py` (silence trimmed, 75 Hz high-pass, 2:1 compression, -18 LUFS, 48 kHz mono) and is saved as
narration-dt/line-NN.wav. The voice speaks to what is on screen; the suite's name, archeus, is spoken once, in the last line, as ar-KEE-us (written /ɑːrˈkiːəs/ in the ElevenLabs prompt). The same lines,
with these times, are the film's captions: `dist/client/assets/deck-tutor-duo.vtt`. The film's own captions stay on screen; the
voice runs alongside them. `stage-score.swift` takes the folder as its third argument and ducks the music under the voice.

| Starts at (s) | File | Line |
|------|------|------|
| 0.25 | line-11.wav | Meet Deck Tutor, your study partner for boards. |
| 3.80 | line-13.wav | Every organ system, from cardiovascular to embryology. |
| 10.40 | line-14.wav | Ask if it's high yield. You get the testable point, the trap, and the source. |
| 19.40 | line-02.wav | It teaches each slide out loud, one line at a time. |
| 24.90 | line-03.wav | Recall asks it back, then brings it round again when it's due. |
| 29.00 | line-04.wav | Mark up any figure, right where it matters. |
| 33.70 | line-06.wav | Press Sync, and your study moves over from your Mac, on your own Wi-Fi. |
| 38.70 | line-07.wav | Open it up, and your ink is right where you left it. |
| 46.30 | line-09.wav | On your Mac, and in your pocket. |
| 50.15 | line-12.wav | Teach, recall, ask, mark up. Everything you need for boards, in one place. |
| 58.00 | line-10.wav | archeus Deck Tutor. On iPhone and Mac. |

The film opens on the content: every organ system, then one highlighted line answered as high yield, with its trap and its
source. The deck on film is made up (`recorder/tour/systems.py`). line-01, line-05 and line-08 are no longer used.

Render: `film/recorder/render-all.sh`. Score alone: `stage-score dt score.wav narration-dt` (`stage-score.swift`, which ducks the music under the voice).
