#!/usr/bin/env python3
"""Builds "archeus website.html": the whole site as one file to send around, with the six app pages as views
(#/classroom, #/deck-tutor/all, ...). Fonts, images and smaller copies of the films are inlined; keep it under ~30 MB.
Run: tools/share-films.sh <dir> once (and again when a film changes), then python3 -I tools/share-file.py <dir>
"""
import re, base64, os, sys
from collections import Counter
HERE = os.path.dirname(os.path.abspath(__file__))
C = os.path.join(HERE, '..', 'dist', 'client') + '/'
DIR = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else '.')
V = DIR + '/v/'          # smaller copies of the films, made by tools/share-films.sh
OUT = DIR + '/archeus website.html'
MT = {'.webp': 'image/webp', '.png': 'image/png', '.otf': 'font/otf', '.mp4': 'video/mp4', '.vtt': 'text/vtt'}
cache = {}

def uri(name):
    name = name.split('?')[0]
    if name not in cache:
        base = os.path.basename(name)
        path = V + base if base.endswith('.mp4') else C + name
        cache[name] = f'data:{MT[os.path.splitext(name)[1]]};base64,' + base64.b64encode(open(path, 'rb').read()).decode()
    return cache[name]

s = open(C + 'index.html').read()

# The six app pages become views of this one file, at #/classroom, #/deck-tutor, …
APPS = ['classroom', 'deck-tutor', 'clinical', 'residency', 'omfs', 'ortho']
views = []
for k in APPS:
    p = open(C + k + '.html', encoding='utf-8').read()
    title = re.search(r'<title>(.*?)</title>', p).group(1)
    tint = re.search(r'style="--tint:([^"]+)"', p).group(1)
    frag = p[p.find('<nav class="pnav"'):p.find('</main>') + 7]
    frag = frag.replace('<main id="main">', '<div class="app-main">', 1)[:-7] + '</div>'
    ids = set(re.findall(r'\sid="([^"]+)"', frag))
    frag = re.sub(r'(\s(?:id|aria-controls|aria-labelledby|aria-describedby|for))="([^"]+)"',
                  lambda m: m.group(1) + '="' + ' '.join(k + '--' + t if t in ids else t for t in m.group(2).split()) + '"', frag)
    frag = re.sub(r'href="#([^"/]*)"', lambda m: f'href="#/{k}/{m.group(1)}"' if m.group(1) in ids else m.group(0), frag)
    views.append(f'<div class="app-view" id="view-{k}" data-title="{title}" style="--tint:{tint}" hidden>\n{frag}\n</div>')
s = s.replace('<main id="account-pages"', '\n'.join(views) + '\n<main id="account-pages"', 1)
s = re.sub(r'href="(classroom|deck-tutor|clinical|residency|omfs|ortho)\.html#([a-z-]+)"', r'href="#/\1/\2"', s)
s = re.sub(r'href="(classroom|deck-tutor|clinical|residency|omfs|ortho)\.html"', r'href="#/\1"', s)
s = s.replace('href="index.html#', 'href="#').replace('href="index.html"', 'href="#top"')
s = s.replace('</head>', '<link rel="stylesheet" href="apps.css?v=share">\n</head>', 1)

# Stylesheets inline, with their fonts and images.
def css(m):
    t = open(C + m.group(1)).read()
    if m.group(1) == 'apps.css': t = t.replace('.js .reveal', '.js .app-view .reveal')
    t = re.sub(r'url\((assets/[^)]+)\)', lambda u: f'url("{uri(u.group(1))}")', t)
    return '<style>\n' + t + '\n</style>'
s = re.sub(r'<link rel="stylesheet" href="([a-z]+\.css)\?v=[^"]*">', css, s)

# Deferred scripts become inline scripts at the end of the body, in the same order.
scripts = re.findall(r'<script defer src="([a-z-]+\.js)\?v=[^"]*"></script>', s)
s = re.sub(r'<script defer src="[^"]+"></script>\n?', '', s)
s = re.sub(r'<link rel="preload"[^>]*>\n?', '', s)
s = re.sub(r'<meta property="og:image"[^>]*>\n?', '', s)

# Assets used once go inline; images used more than once are stored once in a table and filled in on load.
ATTR = r'(src|poster|data-shot|href)="(assets/[^"]+)"'
refs = Counter(m.group(2).split('?')[0] for m in re.finditer(ATTR, s))
shared = sorted(n for n, c in refs.items() if c > 1)
key = {n: i for i, n in enumerate(shared)}
def attr(m):
    a, n = m.group(1), m.group(2).split('?')[0]
    return f'{a}="" data-xa="{a}:{key[n]}"' if n in key else f'{a}="{uri(n)}"'
s = re.sub(ATTR, attr, s)
# One element with two shared assets: merge into one data-xa.
s = re.sub(r'data-xa="([^"]+)"([^<>]*?) data-xa="([^"]+)"', r'data-xa="\1;\3"\2', s)

fill = ('// Images used more than once in the page are stored once, here.\n'
        'const A=[' + ','.join('"' + uri(n) + '"' for n in shared) + '];\n'
        "for(const el of document.querySelectorAll('[data-xa]')){for(const p of el.dataset.xa.split(';')){const [a,k]=p.split(':');el.setAttribute(a,A[+k]);}el.removeAttribute('data-xa');if(el.tagName==='SOURCE')el.parentElement.load();}")
js = '<script>\n' + fill + '\n</script>\n'
for f in scripts:
    js += '<script>\n' + open(C + f).read().replace("'assets/orb.png'", "'" + uri('assets/orb.png') + "'") + '\n</script>\n'
js += '<script>\n' + open(HERE + '/share-views.js').read() + '\n</script>\n'
s = s.replace('</body>', js + '</body>')

s = s.replace("preview.href=key+'.html';", "preview.href='#/'+key;")

# No server here: a profile stays in this browser.
s = s.replace('<body id="top" data-hosted>', '<body id="top">')

open(OUT, 'w').write(s)
print('assets left:', sorted(set(re.findall(r'assets/[A-Za-z0-9._-]+', s))), '| shared:', len(shared),
      '| scripts:', scripts, '| MB:', round(os.path.getsize(OUT) / 1048576, 2))
