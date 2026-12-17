#!/bin/bash
# Smaller copies of the six films for tools/share-file.py, in <dir>/v. Two-pass x264, AAC 96k.
set -e
A=$(cd "$(dirname "$0")/../dist/client/assets" && pwd)
D=$(cd "${1:-.}" && pwd)/v; mkdir -p "$D"; cd "$D"
FF=${FF:-~/Documents/Codex/2026-12-05/all-right/work/film-encoder/imageio_ffmpeg/binaries/ffmpeg-macos-aarch64-v7.1}
enc(){  # in out w h kbps
 $FF -loglevel error -y -i "$1" -vf "scale=$3:$4:flags=lanczos" -c:v libx264 -preset slow -tune film -b:v ${5}k -pass 1 -passlogfile $2 -an -f mp4 /dev/null &&
 $FF -loglevel error -y -i "$1" -vf "scale=$3:$4:flags=lanczos" -c:v libx264 -preset slow -tune film -b:v ${5}k -pass 2 -passlogfile $2 -pix_fmt yuv420p -c:a aac -b:a 96k -movflags +faststart $2.mp4; }
enc $A/omfs-journey.mp4 omfs-journey 1280 800 630 & enc $A/archeus-chat.mp4 archeus-chat 1280 800 335 &
enc $A/deck-tutor-tour.mp4 deck-tutor-tour 960 600 380 & enc $A/residency-duo.mp4 residency-duo 960 600 380 & wait
enc $A/deck-tutor-duo.mp4 deck-tutor-duo 960 600 380 & enc $A/omfs-duo.mp4 omfs-duo 960 600 380 & wait
rm -f *.log *.mbtree; ls -la *.mp4 | awk '{s+=$5; print $5, $9} END {print s}'
