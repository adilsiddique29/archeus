# The tour deck: a small physiology review across four systems, with real figures.
# Usage: python3 deck.py app ../deck.py   (the Ask film's deck.py lends its figure helpers)
# app/ also needs, as for the Ask film: links to the installed deck_tutor.template.html, archeus_selbar.html,
# tutor_memory_seed.json and tutor_assets/, plus system_desc.json from this folder. Figure proofs go to ../proof/.
import base64, json, sys, math
out = sys.argv[1]
src = open(sys.argv[2]).read()
exec(src[:src.index("rows = [")].replace("out = sys.argv[1]", ""))   # X, Y, loop, svg from the Ask film's deck
F = "font-family='-apple-system,Helvetica Neue,Helvetica,Arial,sans-serif'"
def frame(body, xlab, ylab, xt, yt, X0=96, Y0=452, W=520, H=380):
    s = ["<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 720 540'>",
         "<defs><linearGradient id='bg' x2='0' y2='1'><stop stop-color='#16212f'/><stop offset='1' stop-color='#0f1722'/></linearGradient>",
         "<linearGradient id='hi' x2='1' y2='1'><stop stop-color='#7fd6ff'/><stop offset='1' stop-color='#2aa6f2'/></linearGradient></defs>",
         "<rect width='720' height='540' rx='18' fill='url(#bg)'/><rect x='.5' y='.5' width='719' height='539' rx='17.5' fill='none' stroke='#2b3b4d'/>"]
    for v, x in xt:
        s.append(f"<path d='M{x:.1f} {Y0}V{Y0-H}' stroke='#223142'/><text x='{x:.1f}' y='{Y0+24}' {F} font-size='15' fill='#8094a8' text-anchor='middle'>{v}</text>")
    for v, y in yt:
        s.append(f"<path d='M{X0} {y:.1f}H{X0+W}' stroke='#223142'/><text x='{X0-12}' y='{y+5:.1f}' {F} font-size='15' fill='#8094a8' text-anchor='end'>{v}</text>")
    s.append(f"<path d='M{X0} {Y0-H-8}V{Y0}H{X0+W+8}' fill='none' stroke='#5b6f84' stroke-width='1.6'/>")
    s.append(f"<text x='{X0+W/2}' y='{Y0+52}' {F} font-size='15.5' fill='#a9bccd' text-anchor='middle'>{xlab}</text>")
    s.append(f"<text transform='translate({X0-52} {Y0-H/2}) rotate(-90)' {F} font-size='15.5' fill='#a9bccd' text-anchor='middle'>{ylab}</text>")
    s += body
    s.append("</svg>")
    return "".join(s)
def poly(f, a, b, n=80):
    return "M" + " L".join(f"{x:.1f} {y:.1f}" for x, y in (f(a + (b - a) * i / n) for i in range(n + 1)))
# O2-Hb dissociation: Hill curve, P50 27 and a right shift to P50 33
def ohb():
    px = lambda p: 96 + p * 5.2; sy = lambda s: 452 - s * 3.6
    hill = lambda p50: (lambda p: (px(p), sy(100 * p**2.7 / (p**2.7 + p50**2.7))))
    body = [f"<path d='{poly(hill(27), 0, 100)}' fill='none' stroke='#73879b' stroke-width='2.4'/>",
            f"<path d='{poly(hill(33), 0, 100)}' fill='none' stroke='url(#hi)' stroke-width='3.4'/>",
            f"<path d='M{px(0)} {sy(50)}H{px(27)}V{sy(0)}' fill='none' stroke='#d9c79a' stroke-width='1.4' stroke-dasharray='5 6'/>",
            f"<circle cx='{px(27)}' cy='{sy(50)}' r='4' fill='#d9c79a'/><text x='{px(27)-12}' y='{sy(50)-12}' {F} font-size='14.5' fill='#d9c79a' text-anchor='end'>P50 = 27</text>",
            f"<text x='{px(60)}' y='{sy(78)}' {F} font-size='15.5' font-weight='600' fill='#8fdcff'>Right shift</text>",
            f"<text x='{px(60)}' y='{sy(97)-8}' {F} font-size='15' fill='#8ea1b4'>Baseline</text>"]
    return frame(body, "PO₂ (mmHg)", "Hb saturation (%)", [(v, px(v)) for v in (20, 40, 60, 80, 100)], [(v, sy(v)) for v in (25, 50, 75, 100)])
# Frank-Starling: SV vs EDV, normal and with higher contractility
def starling():
    px = lambda v: 96 + (v - 40) * 3.6; sy = lambda s: 452 - s * 3.3
    curve = lambda k: (lambda v: (px(v), sy(k * (1 - math.exp(-(v - 40) / 55)))))
    body = [f"<path d='{poly(curve(92), 40, 180)}' fill='none' stroke='#73879b' stroke-width='2.4'/>",
            f"<path d='{poly(curve(118), 40, 180)}' fill='none' stroke='url(#hi)' stroke-width='3.4'/>",
            f"<text x='{px(150)}' y='{sy(112)}' {F} font-size='15.5' font-weight='600' fill='#8fdcff'>Contractility up</text>",
            f"<text x='{px(150)}' y='{sy(70)}' {F} font-size='15' fill='#8ea1b4'>Baseline</text>"]
    return frame(body, "End-diastolic volume (mL)", "Stroke volume (mL)", [(v, px(v)) for v in (60, 100, 140, 180)], [(v, sy(v)) for v in (25, 50, 75, 100)])
def wide(d):
    # Fit the figure's ground to the zoom view's exact shape (1184 x 704 at the recording size), square-cornered and full
    # bleed: the app's own image card (12 px corners, white behind, a cyan ring) makes the edge, as it does for a real
    # slide. A ground of another shape, or one with its own rounded rim, lets the card's white show at the corners and sides.
    d = d.replace("viewBox='0 0 720 540'", "viewBox='-110 -9.46 940 558.92'")
    d = d.replace("<rect width='720' height='540' rx='18' fill='url(#bg)'/>", "<rect x='-120' y='-20' width='960' height='580' fill='url(#bg)'/>")
    d = d.replace("<rect x='.5' y='.5' width='719' height='539' rx='17.5' fill='none' stroke='#2b3b4d'/>", "")
    assert "-110 -9.46 940 558.92" in d and "x='-120'" in d and "stroke='#2b3b4d'/>" not in d.split("</defs>")[1][:200]
    return d
def img(name, label, d):
    d = wide(d)
    open(f"{out}/../proof/{name}", "w").write(d)
    return {"src": name, "dataUri": "data:image/svg+xml;base64," + base64.b64encode(d.encode()).decode(), "idx": 0, "ord": 0,
            "label": label, "ar": 1184 / 704, "nw": 940, "rect": {"l": 61, "t": 22, "w": 36, "h": 56}}
C, R, P, A = "Cardiovascular physiology", "Respiratory physiology", "Renal physiology", "Autonomic pharmacology"
rows = [
 {"key": "tour-cv-1", "title": "The pressure–volume loop", "system": C,
  "facts": ["One loop is one beat of the left ventricle.", "Its width is the stroke volume: EDV − ESV.", "The end-systolic corner sits on the ESPVR line."],
  "images": [img("pv-loop.svg", "Pressure–volume loop of the left ventricle", svg(False))]},
 {"key": "tour-cv-2", "title": "Afterload and ventricular emptying", "system": C,
  "facts": ["Higher aortic pressure opposes ventricular ejection.", "At fixed preload and contractility, less blood is ejected on the first beat.",
            "Example: EDV 120 mL. ESV 50 → 65 mL.", "End-systolic volume rises. Stroke volume falls.", "Stroke volume = EDV − ESV."],
  "images": [img("pv-afterload.svg", "Pressure–volume loops at baseline and with higher afterload", svg(True))]},
 {"key": "tour-cv-3", "title": "The Frank–Starling relationship", "system": C,
  "facts": ["More stretch at end-diastole gives a stronger contraction.", "Stroke volume rises with preload, then plateaus.",
            "Positive inotropes shift the whole curve up.", "Heart failure flattens it."],
  "images": [img("starling.svg", "Stroke volume against end-diastolic volume", starling())]},
 {"key": "tour-cv-4", "title": "Cardiac output", "system": C,
  "facts": ["Cardiac output = heart rate × stroke volume.", "At rest: 70 beats/min × 70 mL ≈ 5 L/min.",
            "Mean arterial pressure = cardiac output × total peripheral resistance."], "images": []},
 {"key": "tour-rs-1", "title": "The oxygen–hemoglobin dissociation curve", "system": R,
  "facts": ["The curve is sigmoid because binding is cooperative.", "P50 is the PO₂ at 50% saturation, about 27 mmHg.",
            "A right shift lowers affinity and unloads O₂ to tissue.", "Right shift: ↑ CO₂, ↑ H⁺, ↑ temperature, ↑ 2,3-BPG."],
  "images": [img("ohb.svg", "Oxygen–hemoglobin dissociation curve, baseline and right-shifted", ohb())]},
 {"key": "tour-rs-2", "title": "Ventilation and perfusion", "system": R,
  "facts": ["Both ventilation and perfusion are greatest at the base.", "V/Q is highest at the apex.",
            "A shunt is V/Q = 0. Dead space is V/Q = ∞.", "Supplemental O₂ corrects V/Q mismatch, but not a true shunt."], "images": []},
 {"key": "tour-rn-1", "title": "Glomerular filtration", "system": P,
  "facts": ["GFR is about 125 mL/min.", "Afferent constriction lowers GFR and renal plasma flow.",
            "Efferent constriction raises GFR and lowers renal plasma flow.", "Filtration fraction = GFR / RPF, about 20%."], "images": []},
 {"key": "tour-rn-2", "title": "Renin–angiotensin–aldosterone", "system": P,
  "facts": ["Low renal perfusion releases renin.", "Angiotensin II constricts the efferent arteriole.",
            "Aldosterone retains Na⁺ and secretes K⁺.", "ACE inhibitors raise bradykinin, hence the cough."], "images": []},
 {"key": "tour-ap-1", "title": "Adrenergic receptors", "system": A,
  "facts": ["α₁: vasoconstriction, mydriasis.", "β₁: heart rate and contractility rise.",
            "β₂: bronchodilation, vasodilation in muscle.", "Epinephrine at low dose is β-selective."], "images": []},
 {"key": "tour-ap-2", "title": "Local anesthetics", "system": A,
  "facts": ["They block voltage-gated Na⁺ channels from inside the cell.", "Small, myelinated fibers are blocked first.",
            "Infected tissue is acidic, so less drug is un-ionized and they work poorly.", "Epinephrine prolongs the block by vasoconstriction."], "images": []},
]
json.dump(rows, open(f"{out}/deck_tutor_full.json", "w"))
