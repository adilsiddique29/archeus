#!/bin/zsh
# render.sh -> duo.mp4 (the Residency film on iPhone Duo)
O=/private/tmp/claude-501/s/248281049876/scratchpad/film2/duo
FF=~/Documents/Codex/2026-12-05/all-right/work/film-encoder/imageio_ffmpeg/binaries/ffmpeg-macos-aarch64-v7.1
FONTS=~/Documents/Codex/2026-12-05/all-right/work/archeus/dist/client/assets
ORB=/private/tmp/claude-501/s/248281049876/scratchpad/film2/tour/src
$O/duo-score $O/score.wav || exit 1
$O/duo $O $FONTS $ORB 2>$O/cut.log | $FF -loglevel error -y -f rawvideo -pix_fmt bgra -s 1920x1200 -r 30 -i - -i $O/score.wav \
  -c:v libx264 -crf 17 -preset slow -tune film -pix_fmt yuv420p -c:a aac -b:a 192k -movflags +faststart -shortest $O/duo.mp4
