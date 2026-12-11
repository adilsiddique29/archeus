#!/usr/bin/env python3
# Prepare ElevenLabs narration takes for the films' scores: trim the silence at both ends, high-pass at 75 Hz, compress
# lightly (2:1), match to -18 LUFS with a two-pass loudnorm, and write 48 kHz mono 16-bit WAVs beside them.
# Usage: python3 voice-prep.py <ffmpeg> <take.mp3>...   (writes take.wav next to each take; prints its length)
import json, os, re, subprocess, sys, wave
FF = sys.argv[1]
PRE = ('silenceremove=start_periods=1:start_threshold=-50dB:start_silence=0.02,areverse,'
       'silenceremove=start_periods=1:start_threshold=-50dB:start_silence=0.06,areverse,'
       'highpass=f=75,acompressor=ratio=2:threshold=-20dB:attack=8:release=120,aresample=48000')
for src in sys.argv[2:]:
    base = os.path.splitext(src)[0]; pre = base + '-pre.wav'; out = base + '.wav'
    subprocess.run([FF, '-loglevel', 'error', '-y', '-i', src, '-af', PRE, '-ac', '1', pre], check=True)
    err = subprocess.run([FF, '-i', pre, '-af', 'loudnorm=I=-18:TP=-2:LRA=7:print_format=json', '-f', 'null', '-'],
                         capture_output=True, text=True).stderr
    m = json.loads(re.search(r'\{[^{}]*\}', err[err.rfind('Parsed_loudnorm'):], re.S).group(0))
    af = ('loudnorm=I=-18:TP=-2:LRA=7:measured_I={input_i}:measured_TP={input_tp}:measured_LRA={input_lra}:'
          'measured_thresh={input_thresh}:offset={target_offset}:linear=true,aresample=48000').format(**m)
    subprocess.run([FF, '-loglevel', 'error', '-y', '-i', pre, '-af', af, '-ac', '1', '-c:a', 'pcm_s16le', out], check=True)
    os.remove(pre)
    w = wave.open(out); print('%s %.2f' % (os.path.basename(out), w.getnframes() / w.getframerate()))
