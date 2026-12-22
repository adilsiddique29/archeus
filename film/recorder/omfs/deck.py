#!/usr/bin/env python3
"""Builds the throwaway OMFS deck the journey film records: the app's own slides, units and text, with EVERY textbook
picture taken out, and one original illustration (drawn here) on the slide the film opens.
Usage: python3 deck.py <out dir>   (reads the installed app's deck; never writes to it)"""
import re, base64, json, os, sys

APP = os.path.expanduser('~/Library/Application Support/archeus OMFS/deck')
out = sys.argv[1]
os.makedirs(os.path.join(out, 'omfs_assets'), exist_ok=True)      # empty: the server has no textbook picture to serve
for name in ('omfs_tutor.template.html', 'archeus_selbar.html', 'concepts.json'):
    dst = os.path.join(out, name)
    if os.path.exists(os.path.join(APP, name)) and not os.path.lexists(dst):
        os.symlink(os.path.join(APP, name), dst)
open(os.path.join(out, 'omfs_memory_seed.json'), 'w').write('{}')

F = "font-family='-apple-system,Helvetica Neue,Helvetica,Arial,sans-serif'"


def mandible_svg():
    """A lateral schematic of the mandible with the course of the inferior alveolar nerve. Drawn for the film."""
    bone = ("M140 262 L455 255 C470 245 470 200 462 118 C480 140 505 175 530 178 C555 178 575 150 585 128 "
            "C578 112 592 98 610 100 C628 102 634 118 620 130 C608 150 600 230 594 330 C590 372 572 396 540 401 "
            "C470 406 400 398 330 402 C260 406 190 413 150 406 C118 401 100 372 104 332 C108 300 122 270 140 262Z")
    # crowns and roots, front to back: central, lateral, canine, two premolars, three molars
    teeth = [(150, 22, 1, 62), (174, 22, 1, 64), (198, 26, 1, 78), (228, 30, 1, 66), (262, 30, 1, 66),
             (296, 46, 2, 62), (346, 44, 2, 58), (394, 42, 2, 52)]
    s = [f"<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 720 540'>",
         "<defs><linearGradient id='bg' x2='0' y2='1'><stop stop-color='#16212f'/><stop offset='1' stop-color='#0f1722'/></linearGradient>",
         "<linearGradient id='bn' x2='0' y2='1'><stop stop-color='#22344a'/><stop offset='1' stop-color='#1a2839'/></linearGradient>",
         "<linearGradient id='nv' x2='1'><stop stop-color='#ffd978'/><stop offset='1' stop-color='#f2b84b'/></linearGradient>",
         "<filter id='glow' x='-20%' y='-20%' width='140%' height='140%'><feGaussianBlur stdDeviation='4'/></filter></defs>",
         "<rect width='720' height='540' rx='18' fill='url(#bg)'/>",
         "<rect x='.5' y='.5' width='719' height='539' rx='17.5' fill='none' stroke='#2b3b4d'/>",
         "<g transform='translate(-4 18)'>",
         f"<path d='{bone}' fill='url(#bn)' stroke='#7f98b3' stroke-width='2.2' stroke-linejoin='round'/>"]
    for x, w, roots, h in teeth:
        cx = x + w / 2
        for r in range(roots):
            rx = cx if roots == 1 else x + w * (0.3 if r == 0 else 0.7)
            s.append(f"<path d='M{rx - 4:.1f} 262 Q{rx - 3:.1f} {262 + h * .7:.1f} {rx:.1f} {262 + h} Q{rx + 3:.1f} {262 + h * .7:.1f} {rx + 4:.1f} 262' fill='#2c435a' stroke='#5f7a95' stroke-width='1.2'/>")
        s.append(f"<path d='M{x + 1} 262 C{x} 240 {x + 2} {226 if w < 40 else 232} {cx:.1f} {222 if w < 40 else 230} C{x + w - 2} {226 if w < 40 else 232} {x + w} 240 {x + w - 1} 262Z' fill='#2e475f' stroke='#9db6cf' stroke-width='1.4'/>")
    # third molar: the socket that sits closest to the canal
    s.append("<circle cx='415' cy='300' r='30' fill='none' stroke='#8fdcff' stroke-width='1.6' stroke-dasharray='4 5' opacity='.9'/>")
    # the nerve: mandibular foramen on the inner face of the ramus (dashed), then the canal through the body
    s.append("<ellipse cx='548' cy='236' rx='11' ry='8' fill='none' stroke='#ffd978' stroke-width='2' stroke-dasharray='3 3'/>")
    canal = "M548 236 C536 270 500 318 452 334 C400 351 330 348 270 336"
    s.append(f"<path d='{canal}' fill='none' stroke='#f2b84b' stroke-width='9' opacity='.35' filter='url(#glow)'/>")
    s.append(f"<path d='{canal}' fill='none' stroke='#f6c560' stroke-width='4' stroke-linecap='round'/>")
    s.append("<path d='M270 336 C230 344 196 346 160 340' fill='none' stroke='#f2b84b' stroke-width='2' stroke-dasharray='4 5' opacity='.7'/>")
    # mental foramen and the mental nerve fanning out to the lip and chin
    s.append("<ellipse cx='266' cy='334' rx='9' ry='7' fill='#0f1722' stroke='#ffd978' stroke-width='2'/>")
    s.append("<path d='M260 330 C240 316 222 304 204 298 M262 336 C238 334 214 330 192 324 M264 340 C242 352 220 360 198 362' fill='none' stroke='#ffd978' stroke-width='1.6' stroke-linecap='round' opacity='.85'/>")
    s.append("</g>")

    # labels (the group above is shifted 18 px down and 4 px left; these are placed in panel coordinates)
    s.append("<path d='M544 254L604 300' stroke='#6f88a3' stroke-width='1.2'/><circle cx='544' cy='254' r='3' fill='#ffd978'/>")
    s.append(f"<text x='610' y='296' {F} font-size='16' fill='#ffd978'>Mandibular</text><text x='610' y='316' {F} font-size='16' fill='#ffd978'>foramen</text>")
    s.append("<path d='M416 362L452 468' stroke='#6f88a3' stroke-width='1.2'/><circle cx='416' cy='362' r='3' fill='#ffd978'/>")
    s.append(f"<text x='458' y='474' {F} font-size='16' fill='#ffd978'>Inferior alveolar canal</text>")
    s.append("<path d='M262 352L224 470' stroke='#6f88a3' stroke-width='1.2'/><circle cx='262' cy='352' r='3' fill='#ffd978'/>")
    s.append(f"<text x='218' y='476' {F} font-size='16' fill='#ffd978' text-anchor='end'>Mental foramen</text>")
    s.append("<path d='M411 248L392 164' stroke='#6f88a3' stroke-width='1.2'/><circle cx='411' cy='248' r='3' fill='#8fdcff'/>")
    s.append(f"<text x='392' y='154' {F} font-size='16' fill='#8fdcff' text-anchor='middle'>Third molar</text>")
    s.append(f"<text x='36' y='52' {F} font-size='14' fill='#8094a8' letter-spacing='1.4'>LATERAL VIEW · SCHEMATIC</text>")
    s.append("</svg>")
    return ''.join(s)


rows = json.load(open(os.path.join(APP, 'omfs_tutor_full.json')))
pic = mandible_svg()
open(os.path.join(out, 'ian.svg'), 'w').write(pic)
for r in rows:
    r['images'] = []                                    # no textbook picture anywhere in the film
    r['title'] = re.sub(r'^Key paper — [^:]{1,60} \d{4}[a-z]?: ', 'Key paper: ', r['title'])   # nor an author's name
    if r['title'] == 'The Inferior Alveolar Nerve in Mandibular Surgery':
        # no researcher's name on film, and the closing question in words an ad can use
        r['facts'] = [f.replace("How they'll pimp you — ", "They'll ask you — ") for f in r['facts'] if 'Zisser' not in f]
        gone = 5                                        # the dropped fact; the spoken lines that pointed at it go too
        r['narr'] = [dict(n, target='fact:5' if n['target'] == 'fact:6' else n['target']) for n in r['narr'] if n['target'] != f'fact:{gone}']
        r['images'] = [{'idx': 0, 'src': 'archeus', 'ord': 1, 'label': 'Course of the inferior alveolar nerve (schematic)',
                        'rect': {'l': 62, 't': 20, 'w': 34, 'h': 46},
                        'dataUri': 'data:image/svg+xml;base64,' + base64.b64encode(pic.encode()).decode()}]
json.dump(rows, open(os.path.join(out, 'omfs_tutor_full.json'), 'w'))
print(len(rows), 'slides;', sum(len(r['images']) for r in rows), 'picture')
