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
| 0.6 | The "Meet Residency" card (line-11) | Meet Residency, your guide to the Match. |
| 7.95 | Touch ID matches; the slow incision, flown (line-12) | Get ready for a whole new way to prepare for the residency cycle. |
| 12.667 | Close on the map | Planning for the Match starts here. |
| 21.367 | It unfolds, the list ringed | Open it up, and the programs on your list stand out. |
| 29.767 | A program, then Compare | See how each program trains, and weigh your top choices together. |
| 35.367 | Deadlines, Externships | Never miss a date, from applications to externships. |
| 40.867 | The Rank list | And decide where you'd most like to train. |
| 46.167 | Siri's answer | Siri answers from your own list. |
| 49.367 | Muse and Claude | Ask an AI assistant to update it, from wherever you're working. |
| 57.167 | Recent changes, with Undo | So you stay in control. |
| 63.617 | It folds | Close it, and your list is still right there. |
| 72.567 | End card (line-13) | Residency. On iPhone and Mac. |

line-10 ("Residency. Your guide to the Match.") gave way to the card's line-11 and the end card's line-13.

The film runs 76.27 s. It opens on its "Meet Residency" card (0-4.4 s), then the cold open (4.4-12.0 s) at the app's
door on the folded phone: a touch on Scrub in, the system's Touch ID sheet, the match, and the app's own incision,
slowed and flown: a point of light runs corner to corner, the camera low behind it, and the dimmed blue screen parts to
either side along red-edged walls onto the Map beneath, then draws back to the screen's edges as the Map rises to the
glass, before the camera rushes into the map and cuts to the first close-up. After the fold, the camera draws back to
find the Mac app beside the phone, and the lid closes into the end card; nothing is said about the Mac. The music and
the voice keep the earlier cut's times, moved by `T()` in duo-score.swift (the card, plus the cold open in place of the
earlier film's first 10 frames, and 5.2 s more from the end card on).
Rebuild everything with `film/recorder/duo/drone.sh` (inputs in film/recorder/duo/drone/, the cold open's stills from
drone/door.sh and drone/mac.cjs). Render the score alone: `swiftc -O -swift-version 5 duo-score.swift -o duo-score && ./duo-score score.wav narration-duo`, then put the new soundtrack under the unchanged picture with
`ffmpeg -i film.mp4 -i score.wav -map 0:v -map 1:a -c:v copy -c:a aac -b:a 192k -movflags +faststart -shortest out.mp4`.
