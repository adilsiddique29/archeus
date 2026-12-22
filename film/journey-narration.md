# "From boards to the OR": narration

Voice-over for `journey.swift`, read slowly and warmly, with no hype. Voiced in ElevenLabs (eleven_v4) with an original
designed voice, "archeus film narrator" (American male; quiet, intimate and precise, close to the mic, unhurried), not
modelled on any real person. All 20 lines were re-voiced on the ElevenLabs Creator plan (December 2026), which includes a commercial
licence; the earlier free-plan takes are gone. One take per line, trimmed of silence, high-passed at 75 Hz, lightly compressed (2:1), matched to -18 LUFS and saved as narration/line-NN.wav for
`stage-score.swift`. Each line starts at the film time given (after the chapter-card holds in `journey.swift`) and has to finish before the next cut.
The on-screen titles already carry their own words, so the voice adds to them and doesn't read them out, except to name each app as it is introduced.
Each line speaks to what is on screen, and the chapter cards carry spoken transitions from one stage to the next, and each app is introduced by name on its own card ("Meet …"), which holds while the narrator speaks.
The suite's own name, archeus, is spoken twice, in the second line and the last, as ar-KEE-us (written /ɑːrˈkiːəs/ in the ElevenLabs prompt).
With a voice the music sits 6 dB lower overall and dips 9 dB more under each line (`stage-score.swift`).

| Starts at (s) | File | Line |
|------|------|------|
| 1.10 | line-01.wav | Becoming an oral and maxillofacial surgeon is a long road. |
| 5.60 | line-02.wav | This is the archeus suite. |
| 8.80 | line-04.wav | Meet Deck Tutor, your study partner for boards. |
| 12.40 | ../narration-dt/line-13.wav | Every organ system, from cardiovascular to embryology. |
| 17.40 | line-06.wav | Open a slide, and it teaches it to you, out loud. |
| 22.60 | line-07.wav | Then it checks what stuck, and it stays with you for Step 1. |
| 26.90 | line-08.wav | Once the CBSE is done, it's time to think about residency. |
| 31.50 | line-09.wav | Meet Residency, your guide to the Match. |
| 35.20 | line-10.wav | It puts every program on one map, with your list circled. |
| 42.40 | line-11.wav | See how each program trains. Compare your top choices. And never miss a deadline. |
| 51.40 | ../narration-duo/line-07.wav | Ask an AI assistant to update it, from wherever you're working. |
| 55.20 | line-12.wav | And once you match, the real training begins. |
| 58.70 | line-13.wav | Meet OMFS, built for surgical training. |
| 62.80 | line-14.wav | It holds the anatomy you'll operate on, one search away. |
| 69.50 | ../narration-omfs/line-16.wav | Stuck? Just ask. You get a short answer, and the slide it came from. |
| 79.40 | line-16.wav | In lecture, just hit record. |
| 82.80 | line-17.wav | It types every word as it's said. |
| 87.00 | line-18.wav | And when class ends, it turns the lecture into slides you keep. |
| 92.10 | ../narration-omfs/line-17.wav | Slide through your whole year, one month at a time. |
| 100.50 | ../narration-omfs/line-11.wav | Timefold lays out every slide you've studied, day by day. |
| 105.60 | ../narration-omfs/line-12.wav | Hold and slide, and they turn over to the questions you asked. |
| 109.70 | line-19.wav | From the CBSE, to the Match, to the OR. |
| 113.80 | line-20.wav | archeus is with you, every step of the way. |

The same lines, with these times, are the film's captions: `dist/client/assets/omfs-journey.vtt`.

Render: `film/recorder/render-all.sh`. Score alone: `stage-score suite score.wav narration` (`stage-score.swift`, which ducks the music under the voice).
Lines given as a path are borrowed from the other films.
