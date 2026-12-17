# "Ask archeus": narration

Voice-over for the Ask archeus film (`cut.swift`), in the same voice as `journey-narration.md`: the original designed voice
"archeus film narrator" in ElevenLabs (eleven_v4), voiced on the Creator plan, which includes a commercial licence.
Two takes per line; the better one is trimmed of silence, high-passed at 75 Hz, lightly compressed (2:1), matched to -18 LUFS
and saved as narration-ask/line-NN.wav (48 kHz mono). Lines 5, 8 and 9 are no longer used.
The voice speaks to what is on screen and never reads the title cards out. The suite's name, archeus, is spoken once, in the last line, as ar-KEE-us (written /ɑːrˈkiːəs/ in the ElevenLabs prompt).
The same lines, with these times, are the film's captions: `dist/client/assets/archeus-chat.vtt`.

| Starts at (s) | File | Line |
|------|------|------|
| 2.50 | line-01.wav | Tap the orb on any slide, and ask. |
| 7.40 | line-02.wav | It reads your slide, then answers in plain words, with every point cited. |
| 13.40 | line-03.wav | One tap opens the slide it came from. |
| 16.40 | line-04.wav | Then add a note, right on the slide. |
| 21.60 | line-06.wav | With Beyond on, it can reach past your slides. Anything from the web is labeled. |
| 27.80 | line-06b.wav | Each web point names its page, so you can check it. |
| 33.40 | line-07.wav | It turns your slide into an exam-style vignette. Answer, see why, and grade yourself. |
| 40.95 | line-10.wav | Ask archeus anything, right from your slides. |

Render: `film/recorder/render-all.sh`. Score alone: `stage-score ask score.wav narration-ask` (`stage-score.swift`, which ducks the music under the voice).
