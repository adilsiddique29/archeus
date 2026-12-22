#!/usr/bin/env python3
"""holes.py <ffmpeg> <scene folder>...: finds recorded frames with a dropped tile (Chrome, short of memory or time, can leave a
black block in a screenshot). A frame is reported when part of it is black there but not in a frame close before or after."""
import subprocess, sys, os
from concurrent.futures import ThreadPoolExecutor
W, H, B = 160, 100, 5
def scan(d):
    raw = subprocess.run([sys.argv[1], '-v', 'error', '-threads', '2', '-start_number', '0', '-i', d + '/%05d.jpg', '-vf', 'scale=%d:%d:flags=area,format=gray' % (W, H), '-f', 'rawvideo', '-'], capture_output=True).stdout
    n = len(raw) // (W * H); f = [raw[i * W * H:(i + 1) * W * H] for i in range(n)]
    def blocks(p):       # darkest and brightest of each 5x5 block
        o = []
        for y in range(0, H, B):
            rows = [p[(y + k) * W:(y + k + 1) * W] for k in range(B)]
            for x in range(0, W, B): q = b''.join(r[x:x + B] for r in rows); o.append(max(q))
        return o
    b = [blocks(p) for p in f]; bad = []
    for i in range(n):
        dark = [j for j, v in enumerate(b[i]) if v <= 5]
        near = [b[k] for k in range(max(0, i - 12), min(n, i + 13)) if k != i]
        gone = [j for j in dark if sum(q[j] > 14 for q in near) >= len(near) * .5]
        if len(gone) >= 6: bad.append((i, len(gone)))
    return d, n, bad
with ThreadPoolExecutor(4) as ex:
    for d, n, bad in ex.map(scan, sys.argv[2:]): print(os.path.basename(d), n, 'frames', 'HOLES ' + str(bad[:30]) if bad else 'clean')
