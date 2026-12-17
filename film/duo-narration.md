# "Residency on iPhone Duo": narration

Voice-over in the same voice as `journey-narration.md` and `ask-narration.md`: the original designed voice "archeus film
narrator" in ElevenLabs (eleven_v4), voiced on the Creator plan, which includes a commercial licence. Two takes per line;
the chosen take goes through `voice-prep.py` (silence trimmed, 75 Hz high-pass, 2:1 compression, -18 LUFS, 48 kHz mono)
and is saved as narration-duo/line-NN.wav. The voice speaks to what is on screen and never reads the titles out; the suite's
name, archeus, is spoken once, in the last line, as ar-KEE-us (written /ɑːrˈkiːəs/ in the ElevenLabs prompt). The same lines, with these times, are the film's captions: `dist/client/assets/residency-duo.vtt`.
The film's own captions stay on screen; the voice runs alongside them. 
| Starts at (s) | File | Line |
|------|------|------|
| 0.20 | line-11.wav | Meet Residency, your guide to the Match. |
| 3.50 | line-12.wav | Get ready for a whole new way to prepare for the residency cycle. |
| 12.20 | line-01.wav | Planning for the Match starts here. |
| 14.70 | line-02.wav | Open it up, and the programs on your list stand out. |
| 20.40 | line-03.wav | See how each program trains, and weigh your top choices together. |
| 27.40 | line-04.wav | Never miss a date, from applications to externships. |
| 34.20 | line-05.wav | And decide where you'd most like to train. |
| 38.30 | line-07.wav | Ask an AI assistant to update it, from wherever you're working. |
| 47.10 | line-15.wav | Or just ask. The answer comes from your own list. |
| 53.20 | line-09.wav | Close it, and your list is still right there. |
| 57.75 | line-14.wav | Every program, every deadline, every decision. All in one place. |
| 65.60 | line-13.wav | archeus Residency. On iPhone and Mac. |

line-06, line-08 and line-10 are no longer used. The answers in the ask shot are the app's own, worked out from the made-up list (`recorder/duo/live.cjs`).

Render: `film/recorder/render-all.sh`. Score alone: `stage-score res score.wav narration-duo` (`stage-score.swift`, which ducks the music under the voice).
