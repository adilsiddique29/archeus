#!/bin/zsh
# render-all.sh <sources> <out>: the six films as they are on the site, 2880x1800 at 30 fps, each with its score and voice.
# <sources> holds one folder per film: st-dt, st-omfs, st-res (stage.swift), src-ask (cut.swift), src-tour (tour.swift) and
# src-suite (journey.swift, made here by suite.sh from the first three). How their recordings are made is in
# stage/build.sh, duo/drone.sh, duo/live.sh, shoot2.cjs and tour/shoot.cjs. Then copy the films to dist/client/assets, and run
# captions.py (subtitles and the tables in *-narration.md) and tools/app-pages.py.
set -e
IN=${1:?the folder of sources}; OUT=${2:?where the films go}; R=${0:A:h:h:h}; FF=${FFMPEG:-ffmpeg}
FONTS=$R/dist/client/assets; export WALL_ICONS=$R/film/recorder/wall/icons
mkdir -p $OUT/bin $OUT/mc
for s in stage stage-score cut tour journey; do swiftc -O -swift-version 5 -module-cache-path $OUT/mc $R/film/$s.swift -o $OUT/bin/$s; done
enc() { $FF -v error -y -f rawvideo -pix_fmt bgra -s 2880x1800 -r 30 -i - -i $OUT/$1.wav -vf "scale=out_color_matrix=bt709:out_range=tv,format=yuv420p" \
  -c:v libx264 -preset slow -crf 19 -profile:v high -colorspace bt709 -color_primaries bt709 -color_trc bt709 \
  -af "aresample=192000,alimiter=limit=${3}:level=0:attack=1:release=60,aresample=48000" -c:a aac -b:a 192k -movflags +faststart -shortest $OUT/$2.mp4 }
score() { $OUT/bin/stage-score $1 $OUT/$1.wav $R/film/$2 }
score dt narration-dt; score omfs narration-omfs; score res narration-duo; score ask narration-ask; score tour narration-tour; score suite narration
$OUT/bin/stage dt $IN/st-dt $FONTS 0-62.1 | enc dt deck-tutor-duo 0.8
$OUT/bin/stage omfs $IN/st-omfs $FONTS 0-81.9 | enc omfs omfs-duo 0.64
$OUT/bin/stage res $IN/st-res $FONTS 0-69.7 | enc res residency-duo 0.8
mkdir -p $IN/src-suite
FFMPEG=$FF $R/film/recorder/suite.sh $OUT/bin/stage $IN $FONTS $IN/src-suite
$OUT/bin/cut $IN/src-ask $FONTS | enc ask archeus-chat 0.8
$OUT/bin/tour $IN/src-tour $FONTS | enc tour deck-tutor-tour 0.8
$OUT/bin/journey $IN/src-suite $FONTS | enc suite omfs-journey 0.8
