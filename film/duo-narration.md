# "Residency on iPhone Duo": narration

Voice-over in the same voice as `journey-narration.md` and `ask-narration.md`: the original designed voice "archeus film
narrator" in ElevenLabs (eleven_v4), voiced on the Creator plan, which includes a commercial licence. Two takes per line;
the chosen take goes through `voice-prep.py` (silence trimmed, 75 Hz high-pass, 2:1 compression, -18 LUFS, 48 kHz mono)
and is saved as narration-duo/line-NN.wav. The voice speaks to what is on screen and never reads the titles out; the suite's
name, archeus, is never spoken. The same lines, with these times, are the film's captions: `dist/client/assets/residency-duo.vtt`.
The film's own captions stay on screen; the voice runs alongside them. `duo-score.swift` takes the folder as its second
argument and ducks the music under the voice.

| Starts at (s) | Over | Line |
|------|------|------|
| 1.0 | Close on the map | Planning for the Match starts here. |
| 9.7 | It unfolds, the list ringed | Open it up, and the programs on your list stand out. |
| 18.1 | A program, then Compare | See how each program trains, and weigh your top choices together. |
| 23.7 | Deadlines, Externships | Never miss a date, from applications to externships. |
| 29.2 | The Rank list | And decide where you'd most like to train. |
| 34.5 | Siri's answer | Siri answers from your own list. |
| 37.7 | Muse and Claude | Ask an AI assistant to update it, from wherever you're working. |
| 45.5 | Recent changes, with Undo | So you stay in control. |
| 51.95 | It folds | Close it, and your list is still right there. |
| 55.7 | End card | Residency. Your guide to the Match. |

The film now runs 59.4 s: from 47.5 s the camera flies low over the Command center, pulls back to the whole phone and
folds it (film/drone.swift), so the last two lines start three beats later than in the first cut.
Rebuild everything with `film/recorder/duo/drone.sh` (inputs in film/recorder/duo/drone/). Render: `swiftc -O -swift-version 5 duo-score.swift -o duo-score && ./duo-score score.wav narration-duo`, then put the new soundtrack under the unchanged picture with
`ffmpeg -i film.mp4 -i score.wav -map 0:v -map 1:a -c:v copy -c:a aac -b:a 192k -movflags +faststart -shortest out.mp4`.
