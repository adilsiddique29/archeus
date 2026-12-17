#!/bin/zsh
# NOTE: the picture and score steps at the end are the 1920x1200 cut of 16 December. The films on the site are rendered by
# ../render-all.sh; this file stays for how the recordings were made.
# build.sh <dt|omfs>: rebuilds the Deck Tutor or OMFS film on Mac and iPhone Duo (film/stage.swift, film/stage-score.swift)
# from the inputs kept in film/recorder/stage/cap/ plus the Mac scenes recorded from the real apps. Writes to $O.
#
# Inputs, and how they were made:
#   Mac scenes (recorded here when missing): each app's own page on an exact 30 fps clock, with a made-up deck and state.
#     Deck Tutor: film/recorder/tour/shoot.cjs --scene home|teach|recall|zoom with tour/app/ made by tour/deck.py.
#     OMFS: film/recorder/omfs/shoot.cjs --scene home|teach|record|review with OMFS_FILM_DIR (deck/ from omfs/deck.py) and
#     LECTURE_FAKE_DIR (the app's dev tool, lecture_fake.py, for the scripted lecture; no microphone, no model call).
#   cap/mac/*-synced.png: the Mac after the iPhone synced: the same shoot.cjs with --hold, FILM_MAC_NAME="Maya's MacBook Pro"
#     and ARCHEUS_LINK=on (tour/ also FILM_SERVE=film/recorder/link/serve_named.py), then `shot <png>` in the hold file.
#   cap/phone/*.png: the capture Simulator only (A3694F5F-…), paired to that Mac over the local link with throwaway
#     made-up state, then `xcrun simctl io <udid> screenshot --display=primary` (cover, 1398x2034) or `primary-1` (open).
# Device art, screen masks and the end card's orb come from film/recorder/duo/drone.sh: run it first, or point $DRONE at its
# output.
set -e
FILM=${1:?dt or omfs}
R=${0:A:h:h:h:h}                      # the repo
I=$R/film/recorder/stage
O=${O:-/private/tmp/claude-501/s/248281049876/scratchpad/stage-build}
DRONE=${DRONE:-/private/tmp/claude-501/s/248281049876/scratchpad/drone-build}
FF=~/Documents/Codex/2026-12-05/all-right/work/film-encoder/imageio_ffmpeg/binaries/ffmpeg-macos-aarch64-v7.1
NODE=/Applications/ChatGPT.app/Contents/Resources/cua_node/bin/node
export PLAYWRIGHT=/Applications/ChatGPT.app/Contents/Resources/cua_node/lib/node_modules/playwright
FONTS=$R/dist/client/assets
export WALL_ICONS=$R/film/recorder/wall/icons          # the wall of features: the apps' own icons
A=$O/$FILM; mkdir -p $A/mac $O/mc
ln -sfn $DRONE/bezel $A/bezel; mkdir -p $A/orb; ln -sfn $DRONE/orb/orb-end $A/orb/orb-end; ln -sfn $I/cap/phone $A/phone

# The Mac scenes
if [[ $FILM == dt ]]; then
  SCENES=(home teach recall zoom); SYNCED=dt-synced; VOICE=narration-dt; OUT=deck-tutor-duo; END=57.2
  for s in $SCENES; do [[ -d $A/mac/$s ]] || (cd $R/film/recorder/tour && $NODE shoot.cjs --scene $s --out $A/mac/$s); done
else
  SCENES=(home teach record review); SYNCED=om-synced; VOICE=narration-omfs; OUT=omfs-duo; END=87.6
  : ${OMFS_FILM_DIR:?the folder holding deck/ from omfs/deck.py}; : ${LECTURE_FAKE_DIR:?the folder holding lecture_fake.py}
  for s in $SCENES; do [[ -d $A/mac/$s ]] || (cd $R/film/recorder/omfs && $NODE shoot.cjs --scene $s --out $A/mac/$s); done
fi
mkdir -p $A/mac/$SYNCED; $FF -loglevel error -y -i $I/cap/mac/$SYNCED.png -q:v 2 $A/mac/$SYNCED/00000.jpg

# Picture, score, then both together
swiftc -O -swift-version 5 -module-cache-path $O/mc $R/film/stage.swift -o $O/stage
swiftc -O -swift-version 5 -module-cache-path $O/mc $R/film/stage-score.swift -o $O/stage-score
$O/stage $FILM $A $FONTS 0-$END 2>$O/$FILM.log | $FF -loglevel error -y -f rawvideo -pix_fmt bgra -s 1920x1200 -r 30 -i - \
  -c:v libx264 -crf 12 -preset slow -tune film -pix_fmt yuv420p $O/$FILM-pic.mp4
$O/stage-score $FILM $O/$FILM-score.wav $R/film/$VOICE
$FF -loglevel error -y -i $O/$FILM-pic.mp4 -i $O/$FILM-score.wav -map 0:v -map 1:a -c:v libx264 -crf 17 -preset slow -tune film \
  -pix_fmt yuv420p -c:a aac -b:a 192k -movflags +faststart -shortest $O/$OUT.mp4
echo "wrote $O/$OUT.mp4"
