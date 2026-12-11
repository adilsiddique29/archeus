# "Deck Tutor, start to finish": narration

Voice-over in the same voice as `journey-narration.md` and `ask-narration.md`: the original designed voice "archeus film
narrator" in ElevenLabs (eleven_v4), voiced on the Creator plan, which includes a commercial licence. Two takes per line;
the chosen take goes through `voice-prep.py` (silence trimmed, 75 Hz high-pass, 2:1 compression, -18 LUFS, 48 kHz mono)
and is saved as narration-tour/line-NN.wav. The voice speaks to what is on screen and never reads the titles out; the suite's
name, archeus, is never spoken. The same lines, with these times, are the film's captions: `dist/client/assets/deck-tutor-tour.vtt`.
The Teach shot (9.6 to 16.8 s) carries the app's own voice reading the slide, so the narrator stays out of it; line 2
hands over to it. `tour-score.swift` takes the folder as its third argument and ducks the music under both voices.

| Starts at (s) | Over | Line |
|------|------|------|
| 2.8 | Home, the search | It counts down to your exam, and finds any slide as you type. |
| 7.95 | It teaches every slide. | Press Teach, and listen. |
| 18.3 | The figure, the pen | Open any figure full size, and mark it up. |
| 24.3 | Recall | Each card comes straight from the slide's own facts. |
| 29.55 | Systems | Every system, and how much you've covered. |
| 34.5 | Notes | Jot down what clicked, right beside it. |
| 40.3 | The chat | The answer comes from your slides, with its source. |
| 43.8 | End card | Deck Tutor. Your study partner for boards. |

Render: `swiftc -O -swift-version 5 tour-score.swift -o tour-score && ./tour-score score.wav <teach frames dir> narration-tour`, then put the new soundtrack under the unchanged picture with
`ffmpeg -i film.mp4 -i score.wav -map 0:v -map 1:a -c:v copy -c:a aac -b:a 192k -movflags +faststart -shortest out.mp4`.
