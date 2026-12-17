"""Gives the capture Simulator's OMFS app the lecture the film records on the Mac (lecture_script.py): the same three topics,
cut where the film stops (1:50). Usage: python3 phone_lecture.py "<app data>/Library/Application Support"   (film data only)"""
import json, os, sys, shutil
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import lecture_script as S
base = sys.argv[1]; LID = 'lr_mxqxqhkt'; END = 110; WHEN = 1797518490            # Dec 17, 2026, 9:41
rec = base + '/Record/default.json'; D = json.load(open(rec)); tr = base + '/Link/files/default/' + D['lectures'][LID]['tr']; L = json.load(open(tr))
for f in (rec, tr):
    if not os.path.exists(f + '.film-bak'): shutil.copy2(f, f + '.film-bak')
paras, segs, chunks, t = [], [], [], 0.0
for sec in S.sections:
    start = t
    for group in (sec[:4], sec[4:]):
        t0, words = t, []
        for sen in group:
            for w in sen.split():
                segs.append([len(w), round(t, 2), round(1 / S.WPS, 2)]); words.append(w); t += 1 / S.WPS
            t += S.PAUSE
        paras.append((t0, t - S.PAUSE, ' '.join(words), len(words)))
    t += 1.0
P0, C0 = dict(L['paras'][0]), dict(L['chunks'][0])
paras = [p for p in paras if p[0] < END]
n = sum(p[3] for p in paras)
L['paras'] = [dict(P0, i=i, t0=round(a, 1), t1=round(min(b, END), 1), text=x, words=w, wpm=round(w / max(1, b - a) * 60, 1)) for i, (a, b, x, w) in enumerate(paras)]
L['chunks'] = [dict(C0, i=i, t0=p['t0'], t1=p['t1']) for i, p in enumerate(L['paras'])]
L['segs'] = segs[:n]; L['words'] = n; L['d'] = float(END); L['c'] = WHEN
for m, at in zip(L['marks'], (36.0, 73.0)): m['t'] = at
json.dump(L, open(tr, 'w'), ensure_ascii=False, separators=(',', ':'))
D['lectures'][LID].update(d=END, c=WHEN, words=n)
for s, w in zip(D['lecdecks'][D['lectures'][LID]['did']]['s'], S.written):
    s['title'] = w['title']; s['facts'] = w['facts']; s['src'].update(t0=w['t0'], t1=w['t1'], how='engine', eng='claude')
json.dump(D, open(rec, 'w'), ensure_ascii=False, separators=(',', ':'))
print(n, 'words', [(p['t0'], p['t1'], p['words']) for p in L['paras']])
