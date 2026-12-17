# "Deck Tutor, start to finish": narration

Voice-over in the same voice as `journey-narration.md` and `ask-narration.md`: the original designed voice "archeus film
narrator" in ElevenLabs (eleven_v4), voiced on the Creator plan, which includes a commercial licence. Two takes per line;
the chosen take goes through `voice-prep.py` (silence trimmed, 75 Hz high-pass, 2:1 compression, -18 LUFS, 48 kHz mono)
and is saved as narration-tour/line-NN.wav. The voice speaks to what is on screen and never reads the titles out; the suite's
name, archeus, is spoken once, in the last line, as ar-KEE-us (written /ɑːrˈkiːəs/ in the ElevenLabs prompt). The same lines, with these times, are the film's captions: `dist/client/assets/deck-tutor-tour.vtt`.
The Teach shot carries a voice reading the slide (teach-0, teach-1), so the narrator stays out of it; line 2 hands over to it.

| Starts at (s) | File | Line |
|------|------|------|
| 2.90 | line-05.wav | Every system, and how much you've covered. |
| 7.90 | line-02.wav | Press Teach, and listen. |
| 10.00 | teach-0.wav | The oxygen–hemoglobin dissociation curve. |
| 13.13 | teach-1.wav | The curve is sigmoid because binding is cooperative. |
| 16.60 | line-03.wav | Open any figure full size, and mark it up. |
| 21.90 | line-04.wav | Each card comes straight from the slide's own facts. |
| 26.20 | line-06.wav | Jot down what clicked, right beside it. |
| 34.90 | line-07.wav | The answer comes from your slides, with its source. |
| 39.20 | line-08.wav | archeus Deck Tutor. Your study partner for boards. |

Render: `film/recorder/render-all.sh`. Score alone: `stage-score tour score.wav narration-tour` (`stage-score.swift`, which ducks the music under the voice).
