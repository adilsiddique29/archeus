#!/usr/bin/env python3
"""Renders the films in 8-second pieces, several at once, then joins each film and adds its sound. Run it again after a stop
and it keeps the finished pieces; delete <out>/parts/<film> to render that film afresh.
Usage: render.py <sources> <out> [film ...]     films: dt omfs res ask tour suite (all of them if none is named)
Environment: FFMPEG, JOBS (pieces at once, default 5)
<sources> and what goes in it: see render-all.sh. The renderers must be in <out>/bin."""
import math, os, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

SRC, OUT = Path(sys.argv[1]).resolve(), Path(sys.argv[2]).resolve()
ROOT = Path(__file__).resolve().parent.parent.parent
FF, FONTS, FPS, PIECE = os.environ.get('FFMPEG', 'ffmpeg'), str(ROOT / 'dist/client/assets'), 30, 8
#        renderer and source folder, seconds, name, narration, loudest peak
FILMS = {'dt': (['stage', 'dt', 'st-dt'], 62.1, 'deck-tutor-duo', 'narration-dt', .8),
         'omfs': (['stage', 'omfs', 'st-omfs'], 87.9, 'omfs-duo', 'narration-omfs', .64),
         'res': (['stage', 'res', 'st-res'], 69.7, 'residency-duo', 'narration-duo', .8),
         'ask': (['cut', 'src-ask'], 44.8, 'archeus-chat', 'narration-ask', .8),
         'tour': (['tour', 'src-tour'], 43.2, 'deck-tutor-tour', 'narration-tour', .8),
         'suite': (['journey', 'src-suite'], 117.8, 'omfs-journey', 'narration', .72)}
CRF = {'suite': '21'}      # the rest 19; the longest film has to stay under GitHub's 100 MB a file
COLOR = ['-colorspace', 'bt709', '-color_primaries', 'bt709', '-color_trc', 'bt709']
env = {**os.environ, 'WALL_ICONS': str(ROOT / 'film/recorder/wall/icons')}


def piece(job):
    film, i, a, b = job
    out = OUT / 'parts' / film / f'{i:03d}.mp4'
    if out.exists():
        return
    prog = FILMS[film][0]
    cmd = [str(OUT / 'bin' / prog[0])] + ([prog[1]] if prog[0] == 'stage' else []) + [str(SRC / prog[-1]), FONTS, f'{a:g}-{b:g}']
    r = subprocess.Popen(cmd, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, env=env)
    tmp = out.with_suffix('.part.mp4')
    e = subprocess.run([FF, '-v', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'bgra', '-s', '2880x1800', '-r', str(FPS), '-i', '-',
                        '-vf', 'scale=out_color_matrix=bt709:out_range=tv,format=yuv420p', '-c:v', 'libx264', '-preset', 'slow',
                        '-crf', CRF.get(film, '19'), '-profile:v', 'high', *COLOR, str(tmp)], stdin=r.stdout)
    r.stdout.close()
    if r.wait() or e.returncode:
        sys.exit(f'{film} {a}-{b}: renderer {r.returncode}, encoder {e.returncode}')
    tmp.rename(out); print(film, f'{a:g}-{b:g}', flush=True)


def join(film):
    prog, seconds, name, voice, limit = FILMS[film]
    d = OUT / 'parts' / film; wav = OUT / f'{film}.wav'
    subprocess.run([str(OUT / 'bin/stage-score'), film, str(wav), str(ROOT / 'film' / voice)], check=True, stdout=subprocess.DEVNULL)
    (d / 'list.txt').write_text(''.join(f"file '{p}'\n" for p in sorted(d.glob('[0-9][0-9][0-9].mp4'))))
    subprocess.run([FF, '-v', 'error', '-y', '-f', 'concat', '-safe', '0', '-i', str(d / 'list.txt'), '-i', str(wav), '-map', '0:v', '-map', '1:a',
                    '-c:v', 'copy', '-af', f'aresample=192000,alimiter=limit={limit}:level=0:attack=1:release=60,aresample=48000',
                    '-c:a', 'aac', '-b:a', '256k', '-movflags', '+faststart', '-shortest', str(OUT / f'{name}.mp4')], check=True)
    print('wrote', f'{name}.mp4', flush=True)


names = sys.argv[3:] or list(FILMS)
jobs = []
for n in names:
    (OUT / 'parts' / n).mkdir(parents=True, exist_ok=True); s = FILMS[n][1]
    jobs += [(n, i, i * PIECE, min(s, (i + 1) * PIECE)) for i in range(math.ceil(s / PIECE))]
with ThreadPoolExecutor(int(os.environ.get('JOBS', 5))) as ex:
    list(ex.map(piece, jobs))
for n in names:
    join(n)
