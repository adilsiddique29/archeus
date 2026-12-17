#!/bin/zsh
# The iPhone Duos on the website (the homepage's Timefold band, the app pages and timefold.html), drawn by the films' own
# model (stage.swift, STILL=...) so the site and the films show one phone. Usage:
#   FFMPEG=... site-phones.sh <stage binary> <the OMFS film's assets folder> <work folder>
# Writes to dist/client/assets/timefold: duo-open.webp, duo-folded.webp, frame.webp (the open Duo head on, its screen cut
# out, laid over a live screen) and open/00-47.webp (it opens, scrubbed by the scroll). The screens are Timefold's own;
# only days whose cards hold no one's face are used.
set -e
BIN=$1; ST=$2; WORK=$3; HERE=${0:A:h}; OUT=$HERE/../../dist/client/assets; T=$OUT/timefold; FF=${FFMPEG:-ffmpeg}
mkdir -p $WORK/open $T/open; export STILL_OUT=$WORK WALL_ICONS=$HERE/wall/icons
[ -f $ST/phone/tf-blank.png ] || $FF -v error -y -f lavfi -i color=black:s=2853x2007 -frames:v 1 $ST/phone/tf-blank.png
STILL="home|-13|-7|4150|180|tf-scroll-150,flat|0|0|3600|180|tf-blank,fold|-14|-6|3700|0|tf-scroll-150" $BIN omfs $ST $OUT 0-1
STILL=$(python3 - <<'P'
import math
def s(x): x=max(0,min(1,x)); return x*x*(3-2*x)
print(",".join("open/%02d|%.2f|%.2f|%.0f|%.2f|tf-scroll-150" % (i, 18-27*s(i/47), -7+3*s(i/47), 3900+200*s(i/47)+650*math.sin(math.pi*s(i/47)), 180*s((i/47-.06)/.86)) for i in range(48)))
P
) $BIN omfs $ST $OUT 0-1 > /dev/null
W=(-c:v libwebp -pix_fmt yuva420p -compression_level 6)
$FF -v error -y -i $WORK/home.png -vf "crop=2900:2280:560:120,scale=2000:-2:flags=lanczos" $W -quality 90 -frames:v 1 $T/duo-open.webp
$FF -v error -y -i $WORK/fold.png -vf "crop=1760:2380:1060:20,scale=1000:-2:flags=lanczos" $W -quality 88 -frames:v 1 $T/duo-folded.webp
# the frame: the open Duo's art less its screen, by the screen's own mask
$FF -v error -y -i $WORK/flat.png -i $ST/bezel/mask1.png -filter_complex "[0]crop=3208:2306:316:47,format=rgba,split[a][b];[b]alphaextract[al];[1]transpose=1,format=gray,scale=3043:2141,pad=3208:2306:82:83:black,negate[hole];[al][hole]blend=all_mode=multiply[m];[a][m]alphamerge,scale=2000:-2:flags=lanczos" $W -quality 90 -frames:v 1 $T/frame.webp
for f in $WORK/open/*.png; do $FF -v error -y -i $f -vf "scale=1600:-2:flags=lanczos" $W -quality 80 -frames:v 1 $T/open/${f:t:r}.webp; done
du -sh $T/open; ls -la $T/*.webp
# the calendar's page turn, from where the page already covers December, to November
mkdir -p $T/book
for i in {0..27}; do $FF -v error -y -i $ST/phone/tf-book-$(printf %03d $((i < 27 ? 36+i : 94))).jpg -vf "scale=1600:-2:flags=lanczos" -c:v libwebp -quality 82 -compression_level 6 -frames:v 1 $T/book/$(printf %02d $i).webp; done
