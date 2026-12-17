#!/bin/zsh
# drone.sh: rebuilds the Residency film for iPhone Duo with its low glides over the screens (film/drone.swift), and the
# journey film's Residency shots, from the inputs kept in film/recorder/duo/drone/. Writes to $O (a scratch folder).
#
# Inputs, and how they were made (the capture Simulator only, A3694F5F-…, with the film's made-up state):
#   drone/cap/open-*.png  the Simulator, open, 2853x2007: ARW_SUPPORT_DIR=<app data>/Documents/film-support ARW_SYNC_DIR=off
#                         ARW_WIFI=off ARW_DOOR=open ARW_WELCOME=0 ARW_UI_ROUTE=view:overview (program:p072, view:compare,
#                         view:deadlines, view:externships, view:rank), then `xcrun simctl io <udid> screenshot --display=primary-1`
#   drone/cap/cover.png   the same, folded (cover screen, 1398x2034), on view:overview, `--display=primary`
#   drone/hi/*.png        the same pages from the app bundle's index.html in Chrome at 10x, with drone/state.json (the
#                         film-support state): `node drone/hi.cjs <Residency5.app>/index.html drone/state.json overview hi/overview.png 10 587 669`
#                         (the program page at 6x and WAIT=3000: Chrome cannot draw its tall sheet at 10x)
# Made here: the device art as PNG (the site's duo-inner/duo-outer.webp), the screen masks from the iPhone Duo device
# type (drone/pdfmask.swift), the end card's orb frames (film/recorder/orb.cjs), the score (film/duo-score.swift).
# The rest of each film is the earlier cut, taken from git (commit b37ed05), and joined with 0.3 s dissolves.
set -e
R=${0:A:h:h:h:h}                      # the repo
I=$R/film/recorder/duo/drone
O=${O:-/private/tmp/claude-501/s/248281049876/scratchpad/drone-build}
FF=~/Documents/Codex/2026-12-05/all-right/work/film-encoder/imageio_ffmpeg/binaries/ffmpeg-macos-aarch64-v7.1
NODE=/Applications/ChatGPT.app/Contents/Resources/cua_node/bin/node
PW=/Applications/ChatGPT.app/Contents/Resources/cua_node/lib/node_modules/playwright
FONTS=$R/dist/client/assets
DT="/Library/Developer/CoreSimulator/Profiles/DeviceTypes/iPhone Duo.simdevicetype/Contents/Resources"
mkdir -p $O/bezel $O/mc
ln -sfn $I/cap $O/cap; ln -sfn $I/hi $O/hi

# Device art and screen masks
$FF -loglevel error -y -i $R/dist/client/assets/duo-inner.webp $O/bezel/mock-inner.png
$FF -loglevel error -y -i $R/dist/client/assets/duo-outer.webp $O/bezel/mock-outer.png
swiftc -O -module-cache-path $O/mc $I/pdfmask.swift -o $O/pdfmask
$O/pdfmask "$DT/1C896A2B-F0D7-405C-8D0F-66E4B80AD044.pdf" $O/bezel/m0.png 1398 2034
$O/pdfmask "$DT/BF0DC480-5EE2-4EC1-B02B-C75E94759832.pdf" $O/bezel/m1.png 2007 2853
$FF -loglevel error -y -i $O/bezel/m0.png -vf "negate,format=gray" $O/bezel/mask0.png
$FF -loglevel error -y -i $O/bezel/m1.png -vf "negate,format=gray" $O/bezel/mask1.png

# The end card's orb (reads the Deck Tutor template, changes nothing)
if [[ ! -d $O/orb/orb-end ]]; then mkdir -p $O/orb; cp $R/film/recorder/orb.cjs $O/orb/; (cd $O/orb && PLAYWRIGHT=$PW $NODE orb.cjs); fi

# Renderer and score
swiftc -O -swift-version 5 -module-cache-path $O/mc $R/film/drone.swift -o $O/drone
swiftc -O -swift-version 5 -module-cache-path $O/mc $R/film/duo-score.swift -o $O/duo-score
$O/duo-score $O/score.wav $R/film/narration-duo
FLYBY_ONLY=44.4-51.4 $O/duo-score $O/fly-j.wav
seg() { $O/drone $O $FONTS $O/orb $2 2>$O/$1.log | $FF -loglevel error -y -f rawvideo -pix_fmt bgra -s 1920x1200 -r 30 -i - \
          -c:v libx264 -crf 12 -preset slow -tune film -pix_fmt yuv420p $O/$1.mp4 }
seg seg-a 17.45-32.2
seg seg-b 47.45-59.4
DUO_NO_CAPTIONS=1 seg seg-j 18.1-25.0

# The earlier cuts
git -C $R show b37ed05:dist/client/assets/residency-duo.mp4 > $O/old-duo.mp4
git -C $R show b37ed05:dist/client/assets/omfs-journey.mp4 > $O/old-journey.mp4
V='fps=30,format=yuv420p,settb=AVTB'

# Residency on iPhone Duo, 59.4 s: earlier 0-17.77 | glides 17.47-32.2 | earlier 31.9-47.77 | ending 47.47-59.4
$FF -loglevel error -y -i $O/old-duo.mp4 -i $O/seg-a.mp4 -i $O/seg-b.mp4 -i $O/score.wav -filter_complex "\
[0:v]trim=start_frame=0:end_frame=533,setpts=PTS-STARTPTS,${V}[o1];[0:v]trim=start_frame=957:end_frame=1433,setpts=PTS-STARTPTS,${V}[o2];\
[1:v]setpts=PTS-STARTPTS,${V}[a];[2:v]setpts=PTS-STARTPTS,${V}[b];\
[o1][a]xfade=transition=fade:duration=0.3:offset=17.4667[x1];[x1][o2]xfade=transition=fade:duration=0.3:offset=31.9[x2];\
[x2][b]xfade=transition=fade:duration=0.3:offset=47.4667[v]" -map "[v]" -map 3:a \
  -c:v libx264 -crf 17 -preset slow -tune film -pix_fmt yuv420p -c:a aac -b:a 192k -movflags +faststart -shortest $O/residency-duo.mp4

# The journey film plays the Duo film 26.4 s later: its glides replace 44.5-51.4, under its own soundtrack plus one flyby
$FF -loglevel error -y -i $O/old-journey.mp4 -i $O/seg-j.mp4 -i $O/fly-j.wav -filter_complex "\
[0:v]trim=start_frame=0:end_frame=1344,setpts=PTS-STARTPTS,${V}[o1];[0:v]trim=start_frame=1528,setpts=PTS-STARTPTS,${V}[o2];\
[1:v]setpts=PTS-STARTPTS,${V}[j];[o1][j]xfade=transition=fade:duration=0.3:offset=44.5[x1];\
[x1][o2]xfade=transition=fade:duration=0.4667:offset=50.9333[v];[2:a]volume=2.0[f];[0:a][f]amix=inputs=2:normalize=0:duration=first[a]" \
  -map "[v]" -map "[a]" -c:v libx264 -crf 17 -preset slow -tune film -pix_fmt yuv420p -c:a aac -b:a 192k -movflags +faststart $O/omfs-journey.mp4
echo "wrote $O/residency-duo.mp4 and $O/omfs-journey.mp4"
