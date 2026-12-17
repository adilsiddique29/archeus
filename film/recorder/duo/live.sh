#!/bin/zsh
# Records every live Residency scene and lays the phone ones on the Duo's screen: live.sh <out dir>
# INDEX: the iPhone app's bundled page; MAC_INDEX: the Mac app's (both read, never written); PLATE: plate.swift, built.
set -e; D=${0:A:h}; C=$D/drone/cap; N=${NODE:-/Applications/ChatGPT.app/Contents/Resources/cua_node/bin/node}; O=$1; mkdir -p $O/phone $O/raw $O/mac
for s in map:open-view-deadlines:867 program:open-program-p072:587 compare:open-view-compare:587 deadlines:open-view-deadlines:587 \
         externships:open-view-externships:587 rank:open-view-rank:587 assist:open-overview:587; do
  n=${s%%:*}; r=${s#*:}; perl -e 'alarm 1500; exec @ARGV' $N $D/live.cjs $n $INDEX $D/drone/state.json $O/raw/$n
  $PLATE $C/${r%%:*}.png ${r##*:} $O/raw/$n $O/phone/rl-$n $C/open-view-deadlines.png; rm -r $O/raw/$n
done
perl -e 'alarm 1500; exec @ARGV' $N $D/live.cjs macask $MAC_INDEX $D/drone/state.json $O/mac/res-ask
