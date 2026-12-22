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
# the suite film's shots come from the first three, so they are made first; then every film (render.py: in pieces, several at once)
mkdir -p $IN/src-suite
FFMPEG=$FF $R/film/recorder/suite.sh $OUT/bin/stage $IN $FONTS $IN/src-suite
FFMPEG=$FF python3 $R/film/recorder/render.py $IN $OUT
