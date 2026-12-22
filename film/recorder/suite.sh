#!/bin/zsh
# suite.sh <stage binary> <stage sources root: st-dt, st-omfs, st-res> <fonts dir> <out dir>
# The suite film's shots: sections of each app's own film (times include its 3.2 s Meet card), as 2880x1800 JPEG frames.
S=$1; IN=$2; FONTS=$3; OUT=$4; FF=${FFMPEG:-ffmpeg}
export STAGE_BARE=1                                   # no grain here: journey.swift lays its own over every frame
sec() { mkdir -p $OUT/$2; $S $1 $IN/$5 $FONTS $3-$4 2>/dev/null | $FF -v error -y -f rawvideo -pix_fmt bgra -s 2880x1800 -r 30 -i - -q:v 2 -start_number 0 $OUT/$2/%05d.jpg }
{ sec dt dt-000 3.2 8.1 st-dt; sec dt dt-159 19.1 24.7 st-dt; sec dt dt-215 24.7 28.4 st-dt; sec dt dt-252 28.4 33.4 st-dt } &
{ sec omfs omfs-000 3.2 9.6 st-omfs; sec omfs omfs-122 15.4 25.5 st-omfs; sec omfs omfs-223 25.5 33.2 st-omfs; sec omfs omfs-317 34.9 39.9 st-omfs; sec omfs omfs-471 47.1 60.9 st-omfs; sec omfs omfs-549 60.9 65.1 st-omfs } &
{ sec res res-089 12.1 19.3 st-res; sec res res-161 19.3 22.3 st-res; sec res res-205 23.7 25.7 st-res; sec res res-235 26.7 30.9 st-res; sec res res-347 37.9 44.9 st-res } &
wait
