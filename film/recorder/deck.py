import base64, json, sys
out = sys.argv[1]
def X(v): return 96 + v * 3.55
def Y(p): return 452 - p * 2.42
def loop(edv, esv, popen, ppeak, pes):
    # one cardiac cycle of the left ventricle, clockwise from end-diastole
    vm = (edv + esv) / 2
    return (f"M{X(edv):.1f} {Y(9):.1f} L{X(edv):.1f} {Y(popen):.1f} "
            f"C{X(edv-14):.1f} {Y(ppeak-2):.1f} {X(vm+12):.1f} {Y(ppeak+4):.1f} {X(vm):.1f} {Y(ppeak+2):.1f} "
            f"S{X(esv+5):.1f} {Y(pes+7):.1f} {X(esv):.1f} {Y(pes):.1f} "
            f"L{X(esv):.1f} {Y(5):.1f} "
            f"C{X(esv+25):.1f} {Y(4.5):.1f} {X(edv-22):.1f} {Y(6):.1f} {X(edv):.1f} {Y(9):.1f}Z")
def svg(both):
    base = loop(120, 50, 80, 118, 100)
    high = loop(120, 65, 108, 148, 137.5)
    f = "font-family='-apple-system,Helvetica Neue,Helvetica,Arial,sans-serif'"
    s = [f"<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 720 540'>",
         "<defs><linearGradient id='bg' x2='0' y2='1'><stop stop-color='#16212f'/><stop offset='1' stop-color='#0f1722'/></linearGradient>",
         "<linearGradient id='hi' x2='1' y2='1'><stop stop-color='#7fd6ff'/><stop offset='1' stop-color='#2aa6f2'/></linearGradient></defs>",
         "<rect width='720' height='540' rx='18' fill='url(#bg)'/>",
         "<rect x='.5' y='.5' width='719' height='539' rx='17.5' fill='none' stroke='#2b3b4d'/>"]
    for v in (40, 80, 120, 160):
        s.append(f"<path d='M{X(v):.1f} {Y(0):.1f}V{Y(165):.1f}' stroke='#223142' stroke-width='1'/>")
        s.append(f"<text x='{X(v):.1f}' y='{Y(0)+24:.1f}' {f} font-size='15' fill='#8094a8' text-anchor='middle'>{v}</text>")
    for p in (40, 80, 120, 160):
        s.append(f"<path d='M{X(0):.1f} {Y(p):.1f}H{X(168):.1f}' stroke='#223142' stroke-width='1'/>")
        s.append(f"<text x='{X(0)-12:.1f}' y='{Y(p)+5:.1f}' {f} font-size='15' fill='#8094a8' text-anchor='end'>{p}</text>")
    s.append(f"<path d='M{X(0):.1f} {Y(168):.1f}V{Y(0):.1f}H{X(170):.1f}' fill='none' stroke='#5b6f84' stroke-width='1.6' stroke-linecap='round'/>")
    s.append(f"<text x='{X(84):.1f}' y='{Y(0)+52:.1f}' {f} font-size='15.5' fill='#a9bccd' text-anchor='middle' letter-spacing='.4'>LV volume (mL)</text>")
    s.append(f"<text transform='translate({X(0)-50:.1f} {Y(84):.1f}) rotate(-90)' {f} font-size='15.5' fill='#a9bccd' text-anchor='middle' letter-spacing='.4'>LV pressure (mmHg)</text>")
    # end-systolic pressure-volume relationship: both end-systolic corners sit on it
    s.append(f"<path d='M{X(10):.1f} {Y(0):.1f}L{X(74):.1f} {Y(160):.1f}' stroke='#d9c79a' stroke-width='1.6' stroke-dasharray='5 6' stroke-linecap='round'/>")
    s.append(f"<text x='{X(76):.1f}' y='{Y(160)+2:.1f}' {f} font-size='14.5' fill='#d9c79a' letter-spacing='.6'>ESPVR</text>")
    if both:
        s.append(f"<path d='{base}' fill='rgba(140,160,180,.05)' stroke='#73879b' stroke-width='2.4' stroke-linejoin='round'/>")
        s.append(f"<path d='{high}' fill='rgba(54,170,255,.10)' stroke='url(#hi)' stroke-width='3.4' stroke-linejoin='round'/>")
        s.append(f"<circle cx='{X(50):.1f}' cy='{Y(100):.1f}' r='4.5' fill='#73879b'/><circle cx='{X(65):.1f}' cy='{Y(137.5):.1f}' r='5.5' fill='#8fdcff'/>")
        s.append(f"<text x='{X(124):.1f}' y='{Y(132):.1f}' {f} font-size='15.5' font-weight='600' fill='#8fdcff'>Afterload up</text>")
        s.append(f"<text x='{X(124):.1f}' y='{Y(62):.1f}' {f} font-size='15' fill='#8ea1b4'>Baseline</text>")
        s.append(f"<path d='M{X(50):.1f} {Y(-9):.1f}h{X(65)-X(50):.1f}' stroke='#8fdcff' stroke-width='2'/><path d='M{X(65)-7:.1f} {Y(-9)-5:.1f}l7 5l-7 5' fill='none' stroke='#8fdcff' stroke-width='2' stroke-linecap='round' stroke-linejoin='round'/>")
    else:
        s.append(f"<path d='{base}' fill='rgba(54,170,255,.09)' stroke='url(#hi)' stroke-width='3.4' stroke-linejoin='round'/>")
        s.append(f"<circle cx='{X(50):.1f}' cy='{Y(100):.1f}' r='5.5' fill='#8fdcff'/>")
        s.append(f"<path d='M{X(52):.1f} {Y(40):.1f}H{X(118):.1f}' stroke='#8ea1b4' stroke-width='1.4'/><path d='M{X(52)+7:.1f} {Y(40)-5:.1f}l-7 5l7 5M{X(118)-7:.1f} {Y(40)-5:.1f}l7 5l-7 5' fill='none' stroke='#8ea1b4' stroke-width='1.4' stroke-linecap='round' stroke-linejoin='round'/>")
        s.append(f"<text x='{X(85):.1f}' y='{Y(40)-10:.1f}' {f} font-size='15' fill='#c5d3e0' text-anchor='middle'>Stroke volume</text>")
    s.append("</svg>")
    return "".join(s)
def img(name, label, both):
    d = svg(both)
    open(f"{out}/../proof/{name}", "w").write(d)
    return {"src": name, "dataUri": "data:image/svg+xml;base64," + base64.b64encode(d.encode()).decode(), "idx": 0, "ord": 0,
            "label": label, "ar": 720 / 540, "nw": 720, "rect": {"l": 61, "t": 22, "w": 36, "h": 56}}
rows = [
 {"key": "film-pv-1", "title": "The pressure–volume loop", "system": "Cardiovascular physiology",
  "facts": ["One loop is one beat of the left ventricle.", "Its width is the stroke volume: EDV − ESV.",
            "The end-systolic corner sits on the ESPVR line."],
  "images": [img("pv-loop.svg", "Pressure–volume loop of the left ventricle", False)]},
 {"key": "film-pv-2", "title": "Afterload and ventricular emptying", "system": "Cardiovascular physiology",
  "facts": ["Higher aortic pressure opposes ventricular ejection.", "At fixed preload and contractility, less blood is ejected on the first beat.",
            "Example: EDV 120 mL. ESV 50 \u2192 65 mL.", "End-systolic volume rises. Stroke volume falls.", "Stroke volume = EDV \u2212 ESV."],
  "images": [img("pv-afterload.svg", "Pressure–volume loops at baseline and with higher afterload", True)]},
]
json.dump(rows, open(f"{out}/deck_tutor_full.json", "w"))
