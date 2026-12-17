#!/bin/zsh
# NOTE: the film is now drawn whole by stage.swift and rendered by ../render-all.sh; this file stays for how the stills, device
# art and masks were made.
# drone.sh: rebuilds the Residency film for iPhone Duo with its low glides over the screens (film/drone.swift), its cold
# open at the app's door and its ending beside the Mac (film/stage.swift, `res`), and the journey film's Residency shots,
# from the inputs kept in film/recorder/duo/drone/. Writes to $O (a scratch folder).
#
# Inputs, and how they were made (the capture Simulator only, A3694F5F-…, with the film's made-up state):
#   drone/cap/open-*.png  the Simulator, open, 2853x2007: ARW_SUPPORT_DIR=<app data>/Documents/film-support ARW_SYNC_DIR=off
#                         ARW_WIFI=off ARW_DOOR=open ARW_WELCOME=0 ARW_UI_ROUTE=view:overview (program:p072, view:compare,
#                         view:deadlines, view:externships, view:rank), then `xcrun simctl io <udid> screenshot --display=primary-1`
#   drone/cap/cover.png   the same, folded (cover screen, 1398x2034), on view:overview, `--display=primary`
#   drone/hi/*.png        the same pages from the app bundle's index.html in Chrome at 10x, with drone/state.json (the
#                         film-support state): `node drone/hi.cjs <Residency5.app>/index.html drone/state.json overview hi/overview.png 10 587 669`
#                         (the program page at 6x and WAIT=3000: Chrome cannot draw its tall sheet at 10x)
#   drone/cap/res-*       the cold open, folded, on view:map at the door, its clock ARW_NOW=2026-12-17T00:41:00.000Z (7:41 pm,
#                         "Evening list."), with Touch ID enrolled in the Simulator (notifyutil com.apple.BiometricKit.enrollmentChanged):
#                         res-door.png (ARW_DOOR=shut), res-touchid.png (Scrub in tapped: the system's sheet), res-map.png
#                         (past it, My list only off: 114 on the map), res-cut.mp4 (the app's incision, one still per launch
#                         with ARW_DOOR=frame:cut:<ms> every 1/30 s from 0 to 1.533 s: drone/door.sh)
#   drone/cap/res-mac.png the Mac app's own page (/Applications/archeus residency.app, read only) in Chrome at 1280x800 3x with
#                         drone/state.json, past its door: `node drone/mac.cjs <app>/Contents/Resources/web/index.html drone/state.json <out>`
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

# The cold open's and the ending's stage (stage.swift reads its stills from here)
mkdir -p $O/st-res/phone $O/st-res/mac/res-page
ln -sfn $O/bezel $O/st-res/bezel; ln -sfn $O/orb $O/st-res/orb
for f in door touchid map; do cp $I/cap/res-$f.png $O/st-res/phone/; done
cp $I/cap/cover.png $O/st-res/phone/res-cover.png
$FF -loglevel error -y -i $I/cap/res-take.mov -vf fps=30 -start_number 0 $O/st-res/phone/res-take-%03d.png
ln -sfn $I/hi $O/st-res/hi                                  # the wall of features' small screens
export WALL_ICONS=$R/film/recorder/wall/icons                # and the apps' own icons
$FF -loglevel error -y -i $I/cap/res-mac.png -q:v 1 $O/st-res/mac/res-page/00000.jpg

# Renderers and score
swiftc -O -swift-version 5 -module-cache-path $O/mc $R/film/drone.swift -o $O/drone
swiftc -O -swift-version 5 -module-cache-path $O/mc $R/film/stage.swift -o $O/stage
swiftc -O -swift-version 5 -module-cache-path $O/mc $R/film/duo-score.swift -o $O/duo-score
$O/duo-score $O/score.wav $R/film/narration-duo
FLYBY_ONLY=44.4-51.4 $O/duo-score $O/fly-j.wav
seg() { $O/drone $O $FONTS $O/orb $2 2>$O/$1.log | $FF -loglevel error -y -f rawvideo -pix_fmt bgra -s 1920x1200 -r 30 -i - \
          -c:v libx264 -crf 12 -preset slow -tune film -pix_fmt yuv420p $O/$1.mp4 }
seg seg-a 17.45-32.2
seg seg-b 47.45-59.4
DUO_NO_CAPTIONS=1 seg seg-j 18.1-25.0
stg() { $O/stage res $O/st-res $FONTS $2 2>$O/$1.log | $FF -loglevel error -y -f rawvideo -pix_fmt bgra -s 1920x1200 -r 30 -i - \
          -c:v libx264 -crf 12 -preset slow -tune film -pix_fmt yuv420p $O/$1.mp4 }
stg res-open 0-13.3
stg res-end 66.5-84.5

# The earlier cuts
git -C $R show b37ed05:dist/client/assets/residency-duo.mp4 > $O/old-duo.mp4
git -C $R show b37ed05:dist/client/assets/omfs-journey.mp4 > $O/old-journey.mp4
V='fps=30,format=yuv420p,settb=AVTB'

# Residency on iPhone Duo, 84.5 s: the card and the cold open 0-13.3 | then, 12.3 s later than they were, earlier
# 1.0-17.77 | glides 17.47-32.2 | earlier 31.9-47.77 | ending 47.47-54.6, which dissolves at its 54.2 s (66.5 s) into the
# same picture from stage.swift, and on to the Mac, the wall of features and the end card
$FF -loglevel error -y -i $O/old-duo.mp4 -i $O/seg-a.mp4 -i $O/seg-b.mp4 -i $O/res-open.mp4 -i $O/res-end.mp4 -i $O/score.wav -filter_complex "\
[0:v]trim=start_frame=0:end_frame=533,setpts=PTS-STARTPTS,${V}[o1];[0:v]trim=start_frame=957:end_frame=1433,setpts=PTS-STARTPTS,${V}[o2];\
[1:v]setpts=PTS-STARTPTS,${V}[a];[2:v]setpts=PTS-STARTPTS,${V}[b];\
[o1][a]xfade=transition=fadeblack:duration=0.3:offset=17.4667[x1];[x1][o2]xfade=transition=fadeblack:duration=0.3:offset=31.9[x2];\
[x2][b]xfade=transition=fadeblack:duration=0.3:offset=47.4667[x3];[x3]trim=start_frame=30:end_frame=1638,setpts=PTS-STARTPTS,${V}[mid];\
[3:v]setpts=PTS-STARTPTS,${V}[c];[4:v]setpts=PTS-STARTPTS,${V}[e];[c][mid]concat=n=2:v=1:a=0,${V}[x4];\
[x4][e]xfade=transition=fade:duration=0.4:offset=66.5[v]" -map "[v]" -map 5:a \
  -c:v libx264 -crf 17 -preset slow -tune film -pix_fmt yuv420p -c:a aac -b:a 192k -movflags +faststart -shortest $O/residency-duo.mp4

# The journey film plays the Duo film 26.4 s later: its glides replace 44.5-51.4, under its own soundtrack plus one flyby
$FF -loglevel error -y -i $O/old-journey.mp4 -i $O/seg-j.mp4 -i $O/fly-j.wav -filter_complex "\
[0:v]trim=start_frame=0:end_frame=1344,setpts=PTS-STARTPTS,${V}[o1];[0:v]trim=start_frame=1528,setpts=PTS-STARTPTS,${V}[o2];\
[1:v]setpts=PTS-STARTPTS,${V}[j];[o1][j]xfade=transition=fadeblack:duration=0.3:offset=44.5[x1];\
[x1][o2]xfade=transition=fadeblack:duration=0.4667:offset=50.9333[v];[2:a]volume=2.0[f];[0:a][f]amix=inputs=2:normalize=0:duration=first[a]" \
  -map "[v]" -map "[a]" -c:v libx264 -crf 17 -preset slow -tune film -pix_fmt yuv420p -c:a aac -b:a 192k -movflags +faststart $O/omfs-journey.mp4
echo "wrote $O/residency-duo.mp4 and $O/omfs-journey.mp4"
