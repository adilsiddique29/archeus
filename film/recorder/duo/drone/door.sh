#!/bin/zsh
# door.sh: the Residency door's incision on the capture Simulator's cover screen (A3694F5F-…, folded), one still per launch:
# the app's DEBUG seam ARW_DOOR=frame:cut:<ms> draws the cut at that moment over the app (view:map), with the film's
# made-up state (film-support) and the film's clock. Then res-cut.mp4 from the stills, for drone.sh.
# Usage: door.sh <out dir>   (each launch takes a while: the still is taken after WAIT seconds, default 9)
U=A3694F5F-7163-4A06-B30F-C594A502EE84
D=$(xcrun simctl get_app_container $U com.archeus.residency data)
FF=~/Documents/Codex/2026-12-05/all-right/work/film-encoder/imageio_ffmpeg/binaries/ffmpeg-macos-aarch64-v7.1
mkdir -p $1
for f in $(seq 0 46); do
  o=$1/$(printf %02d $f).png; [[ -s $o ]] && continue
  SIMCTL_CHILD_ARW_SUPPORT_DIR=$D/Documents/film-support SIMCTL_CHILD_ARW_SYNC_DIR=off SIMCTL_CHILD_ARW_WIFI=off \
  SIMCTL_CHILD_ARW_DOOR=frame:cut:$(( (f * 1000 + 15) / 30 )) SIMCTL_CHILD_ARW_WELCOME=0 SIMCTL_CHILD_ARW_UI_ROUTE=view:map \
  SIMCTL_CHILD_ARW_NOW=2026-12-17T00:41:00.000Z xcrun simctl launch --terminate-running-process $U com.archeus.residency >/dev/null
  sleep ${WAIT:-9}
  xcrun simctl io $U screenshot --display=primary $o >/dev/null 2>&1
done
$FF -loglevel error -y -framerate 30 -start_number 0 -i $1/%02d.png -c:v libx264rgb -crf 0 -preset veryslow $1/res-cut.mp4
