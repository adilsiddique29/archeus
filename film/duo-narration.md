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
| 6.867 | Close on the map | Planning for the Match starts here. |
| 15.567 | It unfolds, the list ringed | Open it up, and the programs on your list stand out. |
| 23.967 | A program, then Compare | See how each program trains, and weigh your top choices together. |
| 29.567 | Deadlines, Externships | Never miss a date, from applications to externships. |
| 35.067 | The Rank list | And decide where you'd most like to train. |
| 40.367 | Siri's answer | Siri answers from your own list. |
| 43.567 | Muse and Claude | Ask an AI assistant to update it, from wherever you're working. |
| 51.367 | Recent changes, with Undo | So you stay in control. |
| 57.817 | It folds | Close it, and your list is still right there. |
| 66.767 | End card | Residency. Your guide to the Match. |

The film runs 70.45 s. It opens without a word (0-6.2 s) at the app's door on the folded phone: Scrub in, the
system's Touch ID sheet, the match, and the app's own incision opening onto the map, before the camera rushes into the
map and cuts to the first close-up. After the fold, the camera draws back to find the Mac app beside the phone, and the
lid closes into the end card; nothing is said about the Mac. The music and the voice keep the earlier cut's times,
moved 176 frames later (and 5.2 s more from the end card on) by `T()` in duo-score.swift.
Rebuild everything with `film/recorder/duo/drone.sh` (inputs in film/recorder/duo/drone/, the cold open's stills from
drone/door.sh and drone/mac.cjs). Render the score alone: `swiftc -O -swift-version 5 duo-score.swift -o duo-score && ./duo-score score.wav narration-duo`, then put the new soundtrack under the unchanged picture with
`ffmpeg -i film.mp4 -i score.wav -map 0:v -map 1:a -c:v copy -c:a aac -b:a 192k -movflags +faststart -shortest out.mp4`.
