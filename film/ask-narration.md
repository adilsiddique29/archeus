# "Ask archeus": narration

Voice-over for the Ask archeus film (`cut.swift`), in the same voice as `journey-narration.md`: the original designed voice
"archeus film narrator" in ElevenLabs (eleven_v4), voiced on the Creator plan, which includes a commercial licence.
Two takes per line; the better one is trimmed of silence, high-passed at 75 Hz, lightly compressed (2:1), matched to -18 LUFS
and saved as narration-ask/line-NN.wav (48 kHz mono). Line 5 is sped up 4% (atempo 1.04) to finish before its cut. The Beyond answer was lengthened
(a fuller web answer citing two Wikipedia pages, "Afterload" and "Cardiac output"), which added 4.8 s to that shot and the line
at 38.3 s (line-06b.wav); everything after it moved 4.8 s later.
`score.swift` mixes them in when the folder is given as its second argument; without it the film has music only.
The voice speaks to what is on screen and never reads the title cards out. The suite's name, archeus, is never spoken.
The same lines, with these times, are the film's captions: `dist/client/assets/archeus-chat.vtt`.

| Starts at (s) | Over | Line |
|------|------|------|
| 2.7 | The orb opens the chat | Tap the orb on any slide, and ask. |
| 9.4 | Question sent, the answer streams in | It reads your slide, then answers in plain words, with every point cited. |
| 17.5 | The cited slide opens | One tap opens the slide it came from. |
| 21.75 | Sticky note | Then add a note, right on the slide. |
| 26.45 | Model menu | Pick the model that answers, from quick to most capable. |
| 32.3 | Beyond | With Beyond on, it can reach past your slides. Anything from the web is labeled. |
| 38.3 | The web points and their sources | Each web point names its page, so you can check it. |
| 44.2 | Vignette | It turns your slide into an exam-style vignette. Answer, see why, and grade yourself. |
| 53.2 | Follow-up, Add to folder | Follow up as far as you need, then save the slide to a folder for review. |
| 62.5 | The phone | Same slide. Same note. Right where you left it. |
| 66.5 | End card | Ask anything. Right from your slides. |

Render: `swiftc -O -swift-version 5 score.swift -o score && ./score score.wav narration-ask`, then put the new soundtrack
under the unchanged picture: `ffmpeg -i archeus-chat.mp4 -i score.wav -map 0:v -map 1:a -c:v copy -c:a aac -b:a 192k -movflags +faststart -shortest out.mp4`.
