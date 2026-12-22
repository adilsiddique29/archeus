# "OMFS on Mac and iPhone Duo": narration

Voice-over in the same voice as `duo-narration.md`: the original designed voice "archeus film narrator" in ElevenLabs
(eleven_v4), voiced on the Creator plan, which includes a commercial licence. Two takes per line; the chosen take goes
through `voice-prep.py` (silence trimmed, 75 Hz high-pass, 2:1 compression, -18 LUFS, 48 kHz mono) and is saved as
narration-omfs/line-NN.wav. The voice speaks to what is on screen; the suite's name, archeus, is spoken once, in the last line, as ar-KEE-us (written /ɑːrˈkiːəs/ in the ElevenLabs prompt). The same lines,
with these times, are the film's captions: `dist/client/assets/omfs-duo.vtt`. The film's own captions stay on screen; the
voice runs alongside them. `stage-score.swift` takes the folder as its third argument and ducks the music under the voice.

| Starts at (s) | File | Line |
|------|------|------|
| 0.20 | line-14.wav | Meet OMFS, built for surgical training. |
| 4.00 | line-01.wav | More than four thousand slides, already built in. Search any of them in seconds. |
| 10.00 | line-02.wav | It teaches each one out loud, the figure right beside it. |
| 16.00 | line-16.wav | Stuck? Just ask. You get a short answer, and the slide it came from. |
| 25.90 | line-03.wav | It can record your lectures, too. So all your residency learning stays in one place. |
| 31.20 | line-04.wav | Every word appears as it's spoken, beside the slide you're on. |
| 35.50 | line-05.wav | Then it drafts slides from the lecture, ready to add to your deck. |
| 40.20 | line-06.wav | And it all comes with you. |
| 42.80 | line-08.wav | Play the lecture back on your iPhone, the transcript following along. |
| 47.60 | line-17.wav | Slide through your whole year, one month at a time. |
| 56.00 | line-11.wav | Timefold lays out every slide you've studied, day by day. |
| 61.10 | line-12.wav | Hold and slide, and they turn over to the questions you asked. |
| 65.40 | line-13.wav | Or leaf back through the months. |
| 69.20 | line-09.wav | On your Mac, and in your pocket. |
| 74.15 | line-15.wav | Twelve units, from anatomy to reconstruction. And everything you need to learn them. |
| 83.80 | line-10.wav | archeus OMFS. On iPhone and Mac. |

The film opens on the built-in slides; recording a lecture comes after, as one more thing it does. line-07 is no longer used.

Picture: `stage.swift` (omfs), from the Mac recordings and iPhone Duo screenshots in film/recorder/stage/. The Timefold
shots come from the iPhone app's own Timefold, recorded on the iPhone Duo simulator with its made-up demo history and a film
deck whose card pictures are Wikimedia Commons images (credited, with their licences, in the film's transcript on the site). 
Render: `film/recorder/render-all.sh`. Score alone: `stage-score omfs score.wav narration-omfs` (`stage-score.swift`, which ducks the music under the voice).
