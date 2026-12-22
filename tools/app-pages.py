#!/usr/bin/env python3
"""Builds one in-depth page per app (classroom.html, deck-tutor.html, …) in dist/client.

Most facts on these pages are on the homepage too: its app sections, film transcripts, pricing and FAQ. The
"Everything in <app>" section lists every feature of the app, from tools/app-features.py (read from each app's code).
The header, footer, icon gradient and downloads dialog are copied from index.html on each run, so the
pages stay in step with it. Run: python3 tools/app-pages.py
"""
import html, re, pathlib, importlib.util

_spec = importlib.util.spec_from_file_location('app_features', pathlib.Path(__file__).resolve().parent / 'app-features.py')
_feat = importlib.util.module_from_spec(_spec); _spec.loader.exec_module(_feat)
ALL = _feat.ALL

ROOT = pathlib.Path(__file__).resolve().parent.parent / 'dist' / 'client'
INDEX = (ROOT / 'index.html').read_text(encoding='utf-8')
V = '20261221a'          # cache key for apps.css / app-page.js
ORDER = ['classroom', 'deck-tutor', 'clinical', 'residency', 'omfs', 'ortho']
e = html.escape

ICON = {
    'ios': ('iOS', '<rect x="14" y="5" width="20" height="38" rx="5.5"/><path d="M21.5 9h5"/>'),
    'duo': ('<small>Made for</small>iPhone Duo', '<rect x="5" y="9" width="38" height="30" rx="4.5"/><path d="M24 9v30" stroke-dasharray="1.6 2.6"/><circle cx="34" cy="13.5" r=".6" fill="url(#device-ink)"/>'),
    'ipad': ('iPadOS', '<rect x="9" y="5" width="30" height="38" rx="4"/><circle cx="24" cy="8.6" r=".6" fill="url(#device-ink)"/>'),
    'mac': ('macOS', '<rect x="9" y="11" width="30" height="21" rx="2.5"/><path d="M4.5 36.5h39l-2 2.5h-35z"/>'),
}

PLANS = {   # the homepage's pricing section (a proposal; billing is not live)
    'pre': ('Pre-clinical', 'Lectures and boards', 14, ['classroom', 'deck-tutor']),
    'clinic': ('Clinic', 'Patient care and specialty study', 24, ['clinical', 'omfs', 'ortho']),
    'res': ('Residency', 'Applying to OMFS', 16, ['residency', 'omfs']),
    'all': ('All-access', 'Every app, every stage', 29, ORDER),
}
SINGLE = {'classroom': 6, 'deck-tutor': 12, 'clinical': 9, 'residency': 7, 'omfs': 14, 'ortho': 12}

APPS = {
 'classroom': dict(
    name='Classroom', tint='#91bef7', stage='Lectures', when='Pre-clinical years', platforms=['ios', 'duo', 'ipad', 'mac'],
    head='Study the lecture you just heard.',
    lede='Turn your own slides into a quiz. Keep the original slide next to each answer so you can see where it came from.',
    hero=['practice.webp', 'review.webp', 'class-tools.webp'], kind='phone',
    glance=[('Your slides', 'Quizzes come from the lectures you were just taught.'),
            ('The source, beside every answer', 'See exactly which slide an answer came from.'),
            ('On the clock', 'Practice exams with the slide hidden.')],
    features=[('review.webp', 'Speed Review', 'Move through questions and explanations with the source slide close at hand. Bookmark the ones you want to revisit.'),
              ('practice.webp', 'Practice exams', 'Work against the clock with the slide hidden, then go back through your answers.'),
              ('class-tools.webp', 'Your classes', 'Organize lectures by course, track your progress and pair your iPhone with your Mac to take your library with you.')],
    siri='Start speed review in archeus Classroom.',
    sync='Pair your Mac with the iOS app over Wi-Fi and resume the same quiz on the other device.',
    plans=['pre', 'all']),
 'deck-tutor': dict(
    name='Deck Tutor', tint='#b2acfa', stage='Boards', when='CBSE preparation', platforms=['ios', 'duo', 'mac'],
    head='Make every review count.',
    lede='Prepare for the CBSE with a study plan built around your exam date and the decks you still need to cover.',
    hero=['today.webp', 'lesson.webp'], kind='phone',
    glance=[('Built around your exam date', 'A plan that knows how many days are left.'),
            ('It teaches every slide', 'Hear a slide taught, word by word.'),
            ('Ask archeus', 'Answers from your slides, with the source one tap away.')],
    features=[('lesson.webp', 'Slide reader', 'Listen to a lesson, add a note or ask archeus to explain a slide with references to your study material.'),
              ('today.webp', 'Today and progress', 'See your exam countdown, resume your last deck and return to bookmarked slides or your notes.')],
    extras=['tour', 'ask', 'dtfilm', 'timefold', 'annotate'],
    siri='Explain this slide in archeus Deck Tutor.',
    sync='Pair your Mac with the iOS app over Wi-Fi and resume the same slide in Deck Tutor on the other device.',
    plans=['pre', 'all']),
 'clinical': dict(
    name='Clinical', tint='#71d7cc', stage='Clinic', when='Patient care', platforms=['ios', 'duo', 'ipad', 'mac'],
    head='Prepare for the patient ahead.',
    lede='Bring your schedule, procedure checklists and chairside reference together for a day in clinic.',
    hero=['procedures.webp', 'library.webp', 'schedule.webp'], kind='phone',
    glance=[('Ask the attending', 'By voice or text, grounded in the procedure cards.'),
            ('Chairside checklists', 'What to set up, and the steps to follow.'),
            ('Your clinic day', 'Every procedure on your calendar, with its reference.')],
    features=[('library.webp', 'Ask the attending', 'Ask a question by voice or text and get a response grounded in the procedure cards.'),
              ('procedures.webp', 'Chairside checklists', 'Find a procedure by clinical area and review what to set up and the steps to follow.'),
              ('clinic-plan.webp', 'Plan with Claude Duet', 'Draft an appointment plan in Claude Duet. Paste the formatted plan into Clinical or open its plan link to add procedures to your schedule.', 'claude-duet.png'),
              ('schedule.webp', 'Clinic schedule', 'See the procedures on your calendar and open the reference you need for each appointment.')],
    siri='Ask the attending in archeus Clinical.',
    sync='Pair your Mac with the iOS app over Wi-Fi. Clinical carries over your schedule and checklist progress.',
    plans=['clinic', 'all']),
 'residency': dict(
    name='Residency', tint='#b6b5fc', stage='Residency', when='Applications', platforms=['ios', 'duo', 'ipad', 'mac'],
    head='Find the right program for you.',
    lede='Research OMFS programs, plan externships and interviews, and keep deadlines and application tasks in one place.',
    hero=['compare.webp', 'map.webp', 'program-edit.webp'], kind='phone', notch=False,
    glance=[('Every program on one map', 'Filter by four- or six-year track, or narrow it to your list.'),
            ('Deadlines, counting down', 'Externships planned by month, with clashes caught.'),
            ('Every change, with Undo', 'Muse and Claude Duet changes are listed in Recent changes.')],
    features=[('map.webp', 'Program map', 'Explore programs by location and filter by four- or six-year track. Narrow the map to your own list.'),
              ('program-edit.webp', 'Update from Muse or Claude Duet', 'Ask Muse or Claude Duet to change your programs, deadlines, notes or tasks. Residency applies each change and lists it in Recent changes, each with Undo.', 'muse.png claude-duet.png'),
              ('compare.webp', 'Side-by-side comparison', 'Compare training tracks, save notes and keep a checklist for the programs you’re considering.')],
    extras=['duofilm', 'assistants'],
    siri='What’s my next deadline in archeus residency?',
    sync='Pair your Mac with the iOS app over Wi-Fi. Residency keeps your programs, notes and tasks in sync.',
    plans=['res', 'all']),
 'omfs': dict(
    name='OMFS', tint='#8edbfb', stage='Specialty training', when='In residency', platforms=['ios', 'duo', 'mac'],
    head='Know the anatomy. See the approach.',
    lede='Explore oral and maxillofacial surgery by topic, from the landmarks of the mandible to perioperative care and trauma.',
    hero=['decks.webp', 'tmj.webp', 'shift.webp'], kind='phone',
    glance=[('Illustrated lessons', 'The original illustration and its source, side by side.'),
            ('Lectures, recorded', 'Every slide change marked in the recording.'),
            ('Folded or open', 'Made for iPhone Duo.')],
    features=[('shift.webp', 'Today', 'Resume your last deck, bring over your lectures from Mac and ask archeus for an answer with slide citations.'),
              ('tmj.webp', 'Illustrated lessons', 'Explore the temporomandibular joint alongside the original illustration and its source. Listen to the slide or ask a follow-up question.'),
              ('decks.webp', 'Surgical library', 'Move between units, search across decks and see how much of each topic you’ve covered.')],
    extras=['omfsfilm', 'timefold', 'lecture', 'duo'],
    siri='Summarize my last lecture in archeus OMFS.',
    sync='Pair your Mac with the iOS app over Wi-Fi and resume the same slide in OMFS on the other device.',
    plans=['clinic', 'res', 'all']),
 'ortho': dict(
    name='ORTHO', tint='#9ebdf5', stage='Specialty training', when='In residency', platforms=['mac'],
    head='Explore orthodontics in depth.',
    lede='A Mac study library covering growth, diagnosis and treatment planning across 12 units and 138 topics.',
    hero=['ortho-home.webp'], kind='mac',
    glance=[('12 units', 'Growth, diagnosis and treatment planning.'),
            ('138 topics', 'Browse related topics or search the full deck.'),
            ('Spaced review', 'Return to material when it is due.')],
    features=[('ortho-home.webp', 'Daily study plan', 'Start a daily set or resume a unit. Track coverage, take notes and return to material through spaced review.'),
              ('ortho-topics.webp', 'Topic browser', 'Browse related topics or search the full deck. Open a narrated lesson and consult the cited references.')],
    siri=None, sync=None,
    plans=['clinic', 'all']),
}


def section(tag_id):
    """The homepage's own markup for a block, so the films and tours stay identical."""
    m = re.search(r'<section[^>]*id="%s".*?</section>' % re.escape(tag_id), INDEX, re.S)
    return m.group(0) if m else ''


def relink(chunk):
    """Homepage links, rewritten for a page beside it: apps go to their pages, the rest back to the homepage."""
    def fix(m):
        h = m.group(1)
        if h in ORDER:
            return 'href="%s.html"' % h
        if h == 'top':
            return 'href="index.html"'
        return 'href="index.html#%s"' % h
    return re.sub(r'href="#([a-z0-9-]*)"', fix, chunk)


def grab(pattern):
    m = re.search(pattern, INDEX, re.S)
    if not m:
        raise SystemExit('index.html has no ' + pattern)
    return m.group(0)


DEFS = grab(r'<svg width="0" height="0".*?</svg>')
HEADER = relink(grab(r'<header>.*?</header>'))
FOOTER = relink(grab(r'<footer>.*?</footer>'))
DOWNLOADS = relink(grab(r'<dialog id="downloads".*?</dialog>'))


def platforms(keys):
    out = []
    for k in keys:
        label, path = ICON[k]
        out.append('<li data-platform="%s"><svg class="device-icon" viewBox="0 0 48 48" fill="none" stroke="url(#device-ink)" stroke-width="1.7" '
                   'stroke-linecap="round" stroke-linejoin="round" aria-hidden="true" focusable="false">%s</svg><span>%s</span></li>' % (k, path, label))
    return '<ul class="device-support" aria-label="Supported platforms">' + ''.join(out) + '</ul>'


def device(img, alt, kind, eager=False, notch=True):
    load = '' if eager else ' loading="lazy"'
    if kind == 'mac':
        return '<div class="device mac"><div class="screen"><img src="assets/%s" alt="%s"%s></div></div>' % (img, e(alt), load)
    return '<div class="device phone%s"><div class="screen"><img src="assets/%s" alt="%s"%s></div></div>' % ('' if notch else ' no-notch', img, e(alt), load)


def captions(src):
    # narrated films carry a WebVTT file of the narration beside them (assets/<film>.vtt)
    name, _, v = src.partition('?')
    vtt = name[:-4] + '.vtt'
    if not (ROOT / 'assets' / vtt).exists():
        return ''
    return '<track kind="captions" src="assets/%s%s" srclang="en" label="English">' % (vtt, '?' + v if v else '')


def film(key, title, sub, poster, src, label, transcript_from):
    t = re.search(r'<details.*?</details>', section(transcript_from), re.S)
    return ('<section class="pp-film reveal" id="%s"><div class="wrap">'
            '<div class="pp-head"><h2><span class="sheen">%s</span></h2><p>%s</p></div>'
            '<div class="pp-player"><video preload="none" playsinline poster="assets/%s" aria-label="%s"><source src="assets/%s" type="video/mp4">%s</video>'
            '<button class="pp-play" type="button" aria-label="Play %s"><span aria-hidden="true"></span></button></div>%s'
            '</div></section>') % (key, title, sub, poster, e(label), src, captions(src), e(label), t.group(0) if t else '')


def extra(kind, a):
    if kind == 'tour':
        return film('tour', 'Deck Tutor, start to finish.', 'See every system, hear a slide taught, mark up a figure, check what stuck and ask when you’re stuck. 43 seconds, recorded in the app.',
                    'tour-poster.webp?v=20261221a', 'deck-tutor-tour.mp4?v=20261221a', 'Deck Tutor, start to finish', 'tour')
    if kind == 'duofilm':
        return film('film', 'Residency, folded or open.', 'Scrub in with Touch ID and fly down the incision as it opens, then every program on one map and the rest of the app, folded or open on iPhone Duo, and on the Mac. Every screen is the app’s own, with a made-up list.',
                    'duo-film-poster.webp?v=20261221a', 'residency-duo.mp4?v=20261221a', 'Residency, folded or open', 'residency-film')
    if kind == 'dtfilm':
        return film('film', 'Deck Tutor, Mac to iPhone.', 'All 18 systems, and what’s high-yield in any line. Taught aloud, Recall and ink on the Mac; Sync, and the phone opens on the same slide with the same ink. Every screen is the app’s own, with a made-up deck.',
                    'deck-tutor-duo-poster.webp?v=20261221a', 'deck-tutor-duo.mp4?v=20261221a', 'Deck Tutor, Mac to iPhone', 'deck-tutor-film')
    if kind == 'omfsfilm':
        return film('film', 'OMFS, Mac to iPhone.', '4,375 slides already built in: search one, hear it taught, ask about it. It can record your lectures too, and play them back on iPhone Duo. Every screen is the app’s own, with a scripted lecture.',
                    'omfs-duo-poster.webp?v=20261221a', 'omfs-duo.mp4?v=20261221a', 'OMFS, Mac to iPhone', 'omfs-film')
    if kind == 'timefold':
        # the same band as the homepage's (refresh.css), for the two apps that have Timefold
        return ('<section id="timefold" class="tf-home" aria-labelledby="tf-home-title"><div class="tf-home-sky" aria-hidden="true"></div><div class="wrap tf-home-wrap">'
                '<p class="tf-home-eyebrow">New in %s</p><h2 id="tf-home-title"><span class="tf-home-word">Timefold</span></h2>'
                '<p class="tf-home-lede">Every slide you studied, day by day. Fold back through the weeks, see what you covered, and find last Tuesday&rsquo;s slide in a flick.</p>'
                '<a class="tf-home-link" href="timefold.html">Explore Timefold <span aria-hidden="true">&rsaquo;</span></a>'
                '<a class="tf-home-device" href="timefold.html" aria-label="Explore Timefold">'
                '<img src="assets/timefold/duo-open.webp" alt="Timefold open on iPhone Duo: the days of November in a cascade of cards, each a stack of that day&rsquo;s slides" width="2000" height="1572" loading="lazy" decoding="async">'
                '</a><p class="tf-home-foot">On iPhone and iPhone Duo.</p></div></section>') % a['name']
    if kind == 'ask':
        cards = [('Choose your model.', 'Connect Anthropic for Claude Haiku, Sonnet, Opus and Fable, or Groq for open models: GPT-OSS, Llama, Qwen and Kimi. Or leave it on Automatic.'),
                 ('Go beyond your slides.', 'Turn on Beyond and the question also goes to the web. Those answers are labeled as web, and your slides are still cited first.'),
                 ('Vignette me.', 'A board-style question built from the slide, with five options. Pick one, see why, then grade yourself: Missed, Shaky or Got it.'),
                 ('Keep what matters.', 'Under every answer: Simpler, Deeper, Teach it back, Ask me tomorrow, Note, and Add to folder for the slides it cited.')]
        grid = ''.join('<li><h3>%s</h3><p>%s</p></li>' % (h, p) for h, p in cards)
        return (film('ask', 'Ask archeus.', 'Open the orb on a slide and ask what’s on your mind. Follow the answer back to its source.',
                     'chat-poster.webp?v=20261221a', 'archeus-chat.mp4?v=20261221a', 'Ask archeus', 'ask')
                .replace('</div></section>', '<ul class="pp-cards">%s</ul></div></section>' % grid, 1))
    if kind == 'annotate':
        shots = [('mac-select.webp', 'Select text', 'Select any phrase to bring up its tools: Explain, High-yield?, Flashcard, Read, Highlight and Note.'),
                 ('mac-mark.webp', 'Highlight', 'Mark up the slide the way you would on paper.'),
                 ('mac-note.webp', 'Stickies', 'Notes that stay with the slide.')]
        return tabs('annotate', 'Make the slide your own.', 'Deck Tutor on Mac.', shots)
    if kind == 'lecture':
        shots = [('mac-record.webp', 'Record a lecture', 'Record and transcribe a lecture on your Mac. Each time you change slides, OMFS marks the time in the recording.'),
                 ('mac-audio.webp', 'Review slides', 'Go back to a slide and hear the moment it was taught.')]
        return tabs('lecture', 'Hear the moment behind the slide.', 'OMFS on Mac.', shots)
    if kind == 'duo':
        return ('<section class="pp-duo reveal" id="duo"><div class="wrap"><div class="pp-head"><h2><span class="sheen">Made for iPhone Duo.</span></h2>'
                '<p>OMFS on the cover screen when it’s folded, and on the full screen when it’s open.</p></div>'
                '<div class="pp-duo-pair"><figure><img src="assets/duo-outer.webp" alt="OMFS on the folded iPhone Duo" loading="lazy"><figcaption>Folded</figcaption></figure>'
                '<figure><img src="assets/duo-inner.webp" alt="OMFS on the open iPhone Duo" loading="lazy"><figcaption>Unfolded</figcaption></figure></div></div></section>')
    if kind == 'assistants':
        steps = [('Connect', 'Settings › Assistants shows Muse and Claude &amp; Duet as connected.'),
                 ('Ask', 'Ask for a change to your programs, deadlines, notes or tasks.'),
                 ('Check or undo', 'Residency applies it and lists it in Recent changes, with Undo.')]
        return ('<section class="pp-assist reveal" id="assistants"><div class="wrap"><div class="pp-head">'
                '<p class="pp-eyebrow"><img src="assets/muse.png" alt="" width="28" height="28"><img src="assets/claude-duet.png" alt="" width="28" height="28">Muse and Claude Duet</p>'
                '<h2><span class="sheen">Ask once. It’s on your list.</span></h2>'
                '<p>Connect Muse or Claude Duet in Residency’s Settings, then ask in plain words.</p></div>'
                '<ol class="pp-steps">%s</ol>'
                '<div class="pp-assist-shots"><img src="assets/assist-settings.webp" alt="Residency Settings, with Muse and Claude &amp; Duet connected" loading="lazy">'
                '<img src="assets/assist-recent.webp" alt="Residency’s Recent changes, each with Undo" loading="lazy"></div>'
                '<p class="pp-fine">Screens are Residency’s own, with a made-up list. The requests are examples.</p></div></section>'
                % ''.join('<li><span>%d</span><h3>%s</h3><p>%s</p></li>' % (i + 1, h, p) for i, (h, p) in enumerate(steps)))
    return ''


def sized(html_):
    # the pictures in the extras get their real width and height, so the page doesn't grow as they load
    def dims(name):
        d = (ROOT / 'assets' / name).read_bytes()[:40]
        if d[:4] == b'\x89PNG': return int.from_bytes(d[16:20], 'big'), int.from_bytes(d[20:24], 'big')
        kind = d[12:16]
        if kind == b'VP8 ': return int.from_bytes(d[26:28], 'little') & 0x3fff, int.from_bytes(d[28:30], 'little') & 0x3fff
        if kind == b'VP8X': return int.from_bytes(d[24:27], 'little') + 1, int.from_bytes(d[27:30], 'little') + 1
        if kind == b'VP8L': b = int.from_bytes(d[21:25], 'little'); return (b & 0x3fff) + 1, ((b >> 14) & 0x3fff) + 1
        raise ValueError(name)
    return re.sub(r'<img src="assets/([^"]+)"(?![^>]*\swidth=)', lambda m: '<img src="assets/%s" width="%d" height="%d"' % ((m.group(1),) + dims(m.group(1))), html_)


def everything(key):
    # the standouts as cards, then every feature by group; a platform tag where a feature isn't everywhere
    f = ALL.get(key)
    if not f:
        return ''
    n = APPS[key]['name']
    where = lambda w: ' <span class="pp-where">%s</span>' % e(w) if w else ''
    stars = ''.join('<li><h3>%s%s</h3><p>%s</p></li>' % (e(h), where(w), e(p)) for h, p, w in f['stars'])
    groups = ''.join('<section class="pp-group"><h3>%s</h3><ul>%s</ul></section>'
                     % (e(g), ''.join('<li><strong>%s%s</strong>%s</li>' % (e(h), where(w), e(p)) for h, p, w in items))
                     for g, items in f['groups'])
    note = '<p class="pp-all-note">%s</p>' % e(f['note']) if f.get('note') else ''
    return ('<section class="pp-all reveal" id="all"><div class="wrap"><div class="pp-head"><h2><span class="sheen">Everything in %s.</span></h2>'
            '<p>%s</p></div><ul class="pp-stars">%s</ul><div class="pp-groups">%s</div>%s</div></section>') % (e(n), e(f['sub']), stars, groups, note)


def tabs(key, title, sub, shots):
    btns = ''.join('<button type="button" role="tab" aria-selected="%s" data-i="%d">%s</button>' % ('true' if i == 0 else 'false', i, h) for i, (_, h, _) in enumerate(shots))
    panes = ''.join('<figure class="pp-tab%s" data-i="%d"><img src="assets/%s" alt="%s" loading="lazy"><figcaption>%s</figcaption></figure>'
                    % (' on' if i == 0 else '', i, img, e(h), p) for i, (img, h, p) in enumerate(shots))
    return ('<section class="pp-tabs reveal" id="%s"><div class="wrap"><div class="pp-head"><h2><span class="sheen">%s</span></h2><p>%s</p></div>'
            '<div class="pp-seg" role="tablist" aria-label="%s">%s</div><div class="pp-mac">%s</div></div></section>') % (key, title, sub, e(title), btns, panes)


def unbroken(s):
    """Words that must not split across lines: Wi-Fi, side-by-side, made-up (a word joiner after the hyphen) and iPhone Duo."""
    j = '\u2060'
    return re.sub(r'>[^<>]*', lambda m: m[0].replace('Wi-Fi', f'Wi-{j}Fi').replace('ide-by-side', f'ide-{j}by-{j}side')
                  .replace('made-up', f'made-{j}up').replace('iPhone Duo', 'iPhone\u00a0Duo'), s)


def page(key):
    a = APPS[key]
    n = a['name']
    i = ORDER.index(key)
    prev_k, next_k = ORDER[i - 1], ORDER[(i + 1) % len(ORDER)]
    notch = a.get('notch', True)
    # hero: a fan of phones, or one Mac
    if a['kind'] == 'mac':
        hero = '<div class="pp-hero-mac">%s</div>' % device(a['hero'][0], n + ' sample screen', 'mac', eager=True)
    else:
        hero = '<div class="pp-fan n%d">%s</div>' % (len(a['hero']), ''.join(device(img, n + ' sample screen', 'phone', eager=True, notch=notch) for img in a['hero']))
    glance = ''.join('<li><h3>%s</h3><p>%s</p></li>' % (h, p) for h, p in a['glance'])
    feats = []
    for j, f in enumerate(a['features']):
        img, h, p = f[:3]
        badge = ''.join('<img class="pp-badge" src="assets/%s" alt="" width="34" height="34">' % b for b in f[3].split()) if len(f) > 3 else ''
        feats.append('<article class="pp-feature reveal%s"><div class="pp-feature-copy"><p class="pp-num">%02d</p><h3>%s%s</h3><p>%s</p></div>'
                     '<div class="pp-feature-shot">%s</div></article>' % (' flip' if j % 2 else '', j + 1, badge, h, p,
                                                                         device(img, '%s · %s sample screen' % (n, h), a['kind'], notch=notch)))
    extras = sized(''.join(extra(k, a) for k in a.get('extras', [])))
    siri = ('<section class="pp-siri reveal" id="siri"><div class="wrap"><p class="pp-eyebrow"><span class="siri-mark" aria-hidden="true"></span>Siri</p>'
            '<blockquote>“%s”</blockquote><p>Gloves on, or hands full? Say it, and %s takes it from there.</p></div></section>' % (e(a['siri']), n)) if a['siri'] else ''
    sync = a['sync'] or 'ORTHO is a Mac app.'
    plans = []
    for p in a['plans']:
        title, sub, price, apps = PLANS[p]
        icons = ''.join('<img src="assets/%s.png" alt="%s" title="%s" width="30" height="30">' % (k, APPS[k]['name'], APPS[k]['name']) for k in apps)
        plans.append('<li><h3>%s</h3><p>%s</p><p class="pp-price"><strong>$%d</strong> / month</p><div class="pp-plan-apps">%s</div></li>' % (title, sub, price, icons))
    plans.append('<li class="solo"><h3>%s on its own</h3><p>Just this app.</p><p class="pp-price"><strong>$%d</strong> / month</p>'
                 '<div class="pp-plan-apps"><img src="assets/%s.png" alt="%s" width="30" height="30"></div></li>' % (n, SINGLE[key], key, n))
    more = ''.join('<a class="pp-more-app" href="%s.html" style="--tint:%s"><img src="assets/%s.png" alt="" width="64" height="64"><strong>%s</strong><span>%s</span></a>'
                   % (k, APPS[k]['tint'], k, APPS[k]['name'], e(APPS[k]['head'])) for k in ORDER if k != key)
    sub_links = [('features', 'Features')] + [(k, t) for k, t in [('tour', 'Tour'), ('ask', 'Ask archeus'), ('film', 'Film'), ('assistants', 'Assistants'),
                                                                     ('timefold', 'Timefold'), ('lecture', 'Lectures'), ('duo', 'iPhone Duo')] if k in (a.get('extras') or []) or (k == 'film' and any(x.endswith('film') for x in (a.get('extras') or [])))] \
        + ([('all', 'Everything')] if key in ALL else []) + [('plans', 'Pricing')]   # in page order, so the bar marks the right one
    subnav = ''.join('<a href="#%s">%s</a>' % (k, t) for k, t in sub_links)
    desc = '%s by archeus: %s' % (n, a['lede'])
    og = a['features'][0][0]
    return f'''<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<meta name="theme-color" content="#080a10">
<title>{e(n)} · archeus</title>
<meta name="description" content="{e(desc)}">
<meta property="og:type" content="website">
<meta property="og:site_name" content="archeus">
<meta property="og:title" content="{e(n)} · archeus">
<meta property="og:description" content="{e(a['head'])} {e(a['lede'])}">
<meta property="og:image" content="assets/{og}">
<meta name="twitter:card" content="summary_large_image">
<link rel="icon" type="image/png" href="assets/orb.png">
<link rel="apple-touch-icon" href="assets/orb.png">
<link rel="preload" href="assets/FKGroteskTrial-Regular.otf" as="font" type="font/otf" crossorigin>
<link rel="stylesheet" href="motion.css?v=20261221a">
<link rel="stylesheet" href="site.css?v=20261221a">
<link rel="stylesheet" href="account.css?v=20261221a">
<link rel="stylesheet" href="refresh.css?v=20261221a">
<link rel="stylesheet" href="apps.css?v={V}">
<script>document.documentElement.classList.add('js')</script>
<script defer src="orb.js?v=20261211a"></script>
<script defer src="download-links.js?v=20261210f"></script>
<script defer src="app-page.js?v={V}"></script>
</head>
<body class="app-page" style="--tint:{a['tint']}" data-app="{key}">
<a class="skip-link" href="#overview">Skip to content</a>
{DEFS}
{HEADER}
<nav class="pnav" aria-label="{e(n)}"><div class="wrap pnav-in">
 <a class="pnav-name" href="#overview"><img src="assets/{key}.png" alt="" width="28" height="28">{e(n)}</a>
 <div class="pnav-links">{subnav}</div>
 <button type="button" class="pill bright pnav-get" data-download="{key}">Get {e(n)}</button>
</div></nav>
<main id="main">
<section class="pp-hero" id="overview">
 <div class="pp-glow" aria-hidden="true"></div>
 <div class="wrap pp-hero-copy">
  <img class="pp-icon" src="assets/{key}.png" alt="" width="104" height="104">
  <p class="pp-stage">{e(a['stage'])} <span aria-hidden="true">·</span> {e(a['when'])}</p>
  <h1>{e(n)}</h1>
  <p class="pp-headline"><span class="sheen">{e(a['head'])}</span></p>
  <p class="pp-lede">{e(a['lede'])}</p>
  <div class="pp-cta"><button type="button" class="pill bright" data-download="{key}">Download options</button><a class="pp-link" href="#plans">See pricing <i></i></a></div>
  {platforms(a['platforms'])}
 </div>
 <div class="wrap">{hero}</div>
</section>
<section class="pp-glance reveal" aria-label="At a glance"><ul class="wrap">{glance}</ul></section>
<section class="pp-features" id="features"><div class="wrap">
 <div class="pp-head reveal"><h2><span class="sheen">What’s inside.</span></h2></div>
 {''.join(feats)}
</div></section>
{extras}
{everything(key)}
{siri}
<section class="pp-sync reveal" id="devices"><div class="wrap">
 <div class="pp-head"><h2><span class="sheen">{'Everywhere you study.' if len(a['platforms']) > 1 else 'Made for the Mac.'}</span></h2><p>{e(sync)}</p></div>
 {platforms(a['platforms'])}
</div></section>
<section class="pp-plans reveal" id="plans"><div class="wrap">
 <div class="pp-head"><h2><span class="sheen">Plans with {e(n)}.</span></h2><p>Each plan bundles the apps for one part of training. Switch plans when you move on to the next stage.</p></div>
 <ul class="pp-plan-list">{''.join(plans)}</ul>
 <p class="pp-fine">Proposed pricing in USD. Billing isn’t live yet, so choosing a plan won’t start a subscription or charge you. <a href="index.html#pricing">Compare every plan</a></p>
</div></section>
<section class="pp-more reveal" aria-labelledby="more-title"><div class="wrap">
 <h2 id="more-title">More from archeus</h2>
 <div class="pp-more-grid">{more}</div>
 <nav class="pp-step" aria-label="Previous and next app"><a href="{prev_k}.html"><small>Previous</small>{APPS[prev_k]['name']}</a><a href="{next_k}.html"><small>Next</small>{APPS[next_k]['name']}</a></nav>
</div></section>
</main>
{FOOTER}
{DOWNLOADS}
</body>
</html>
'''


for k in ORDER:
    (ROOT / (k + '.html')).write_text(unbroken(page(k)), encoding='utf-8')
    print('wrote', k + '.html')
