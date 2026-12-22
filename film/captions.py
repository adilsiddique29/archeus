#!/usr/bin/env python3
"""Writes every film's captions (dist/client/assets/<film>.vtt) and prints its narration table, from the one place the
times live: the plans in stage-score.swift. Usage: python3 captions.py [--tables]"""
import os, re, sys, wave
HERE = os.path.dirname(os.path.abspath(__file__)); OUT = HERE + '/../dist/client/assets/'
DT = {2: "It teaches each slide out loud, one line at a time.", 3: "Recall asks it back, then brings it round again when it's due.",
      4: "Mark up any figure, right where it matters.", 6: "Press Sync, and your study moves over from your Mac, on your own Wi-Fi.",
      7: "Open it up, and your ink is right where you left it.", 9: "On your Mac, and in your pocket.", 10: "archeus Deck Tutor. On iPhone and Mac.",
      11: "Meet Deck Tutor, your study partner for boards.", 12: "Teach, recall, ask, mark up. Everything you need for boards, in one place.",
      13: "Every organ system, from cardiovascular to embryology.", 14: "Ask if it's high yield. You get the testable point, the trap, and the source."}
OMFS = {1: "More than four thousand slides, already built in. Search any of them in seconds.", 2: "It teaches each one out loud, the figure right beside it.",
        3: "It can record your lectures, too. So all your residency learning stays in one place.", 4: "Every word appears as it's spoken, beside the slide you're on.",
        5: "Then it drafts slides from the lecture, ready to add to your deck.", 6: "And it all comes with you.",
        8: "Play the lecture back on your iPhone, the transcript following along.", 9: "On your Mac, and in your pocket.", 10: "archeus OMFS. On iPhone and Mac.",
        11: "Timefold lays out every slide you've studied, day by day.", 12: "Hold and slide, and they turn over to the questions you asked.",
        13: "Or leaf back through the months.", 14: "Meet OMFS, built for surgical training.",
        15: "Twelve units, from anatomy to reconstruction. And everything you need to learn them.",
        16: "Stuck? Just ask. You get a short answer, and the slide it came from.",
        17: "Slide through your whole year, one month at a time."}
RES = {1: "Planning for the Match starts here.", 2: "Open it up, and the programs on your list stand out.",
       3: "See how each program trains, and weigh your top choices together.", 4: "Never miss a date, from applications to externships.",
       5: "And decide where you'd most like to train.", 7: "Ask an AI assistant to update it, from wherever you're working.",
       9: "Close it, and your list is still right there.", 11: "Meet Residency, your guide to the Match.",
       12: "Get ready for a whole new way to prepare for the residency cycle.", 13: "archeus Residency. On iPhone and Mac.",
       14: "Every program, every deadline, every decision. All in one place.", 15: "Or just ask. The answer comes from your own list."}
ASK = {1: "Tap the orb on any slide, and ask.", 2: "It reads your slide, then answers in plain words, with every point cited.", 3: "One tap opens the slide it came from.",
       4: "Then add a note, right on the slide.", 6: "With Beyond on, it can reach past your slides. Anything from the web is labeled.",
       '6b': "Each web point names its page, so you can check it.",
       7: "It turns your slide into an exam-style vignette. Answer, see why, and grade yourself.", 10: "Ask archeus anything, right from your slides."}
TOUR = {2: "Press Teach, and listen.", 3: "Open any figure full size, and mark it up.", 4: "Each card comes straight from the slide's own facts.",
        5: "Every system, and how much you've covered.", 6: "Jot down what clicked, right beside it.", 7: "The answer comes from your slides, with its source.",
        8: "archeus Deck Tutor. Your study partner for boards."}
SUITE = {1: "Becoming an oral and maxillofacial surgeon is a long road.", 2: "This is the archeus suite.", 4: "Meet Deck Tutor, your study partner for boards.",
         6: "Open a slide, and it teaches it to you, out loud.", 7: "Then it checks what stuck, and it stays with you for Step 1.", 8: "Once the CBSE is done, it's time to think about residency.",
         9: "Meet Residency, your guide to the Match.", 10: "It puts every program on one map, with your list circled.",
         11: "See how each program trains. Compare your top choices. And never miss a deadline.", 12: "And once you match, the real training begins.",
         13: "Meet OMFS, built for surgical training.", 14: "It holds the anatomy you'll operate on, one search away.", 16: "In lecture, just hit record.",
         17: "It types every word as it's said.", 18: "And when class ends, it turns the lecture into slides you keep.",
         19: "From the CBSE, to the Match, to the OR.", 20: "archeus is with you, every step of the way."}
FILMS = {'dt': ('deck-tutor-duo', 'narration-dt', DT), 'omfs': ('omfs-duo', 'narration-omfs', OMFS), 'res': ('residency-duo', 'narration-duo', RES),
         'ask': ('archeus-chat', 'narration-ask', ASK), 'tour': ('deck-tutor-tour', 'narration-tour', TOUR), 'suite': ('omfs-journey', 'narration', SUITE)}
VOICE = {'teach-0.wav': "The oxygen–hemoglobin dissociation curve.", 'teach-1.wav': "The curve is sigmoid because binding is cooperative."}
TEXTS = {'narration-dt': DT, 'narration-omfs': OMFS, 'narration-duo': RES}
plans = open(HERE + '/stage-score.swift').read()
def stamp(t): return '%02d:%02d:%06.3f' % (t // 3600, t % 3600 // 60, t % 60)
def number(key, body, default=0.0):
    m = re.search(r'\b%s: ([\d.]+)' % key, body); return float(m[1]) if m else default
for film, (out, folder, text) in FILMS.items():
    body = plans[plans.index('    "%s": Plan(' % film):]; body = body[:re.search(r'\n    (//|"\w+": Plan|\])|\n\]', body[10:]).start() + 10]
    pairs = [(float(t), int(n)) for t, n in re.findall(r'\(([\d.]+), (\d+)\)', re.search(r'voice: \[(.*?)\], meet', body, re.S)[1])]
    card, wall, wlen = number('card', body), number('wallAt', body), number('wallLen', body)
    cues = []
    def cue(t, path, words):
        with wave.open(os.path.join(HERE, folder, path)) as w: cues.append((t, t + w.getnframes() / w.getframerate(), words, path))
    for t, n in pairs: cue(t + card + (wlen if wall and t >= wall else 0), 'line-%02d.wav' % n, text[n])
    if 'bare: true' not in body:
        cue(number('meetVoice', body, 0.6), 'line-%02d.wav' % int(number('meet', body)), text[int(number('meet', body))])
        w = re.search(r'wallVoice: "(line-(\d+)\.wav)"', body); cue(wall + card + 0.45, w[1], text[int(w[2])])
    more = re.search(r'lines: \[(.*?)\]', body, re.S)
    for t, f in re.findall(r'\(([\d.]+), "([^"]+)"\)', more[1] if more else ''):
        d, b = os.path.split(f); n = re.match(r'line-(\w+)\.wav', b)
        words = VOICE.get(b) or (TEXTS[os.path.basename(d)] if d else text)[int(n[1]) if n[1].isdigit() else n[1].lstrip('0')]
        cue(float(t), f, words)
    cues.sort()
    for a, b in zip(cues, cues[1:]): assert a[1] < b[0], (film, 'lines overlap', a, b)
    with open(OUT + out + '.vtt', 'w') as f:
        f.write('WEBVTT\n')
        for i, (a, b, words, _) in enumerate(cues, 1):
            end = min(b + 0.6, cues[i][0] - 0.05 if i < len(cues) else b + 0.6)
            f.write('\n%d\n%s --> %s\n%s\n' % (i, stamp(a), stamp(end), words))
    print(out, len(cues), 'cues, last ends %.2f' % cues[-1][1])
    if '--tables' in sys.argv:
        for a, b, words, p in cues: print('| %.2f | %s | %s |' % (a, p, words))
