from pathlib import Path
w=Path('work')
dist=w/'archeus/dist/client'
welcome=(w/'welcome.html').read_text()
intro=welcome[welcome.index('  <div class="intro"'):welcome.index('  <main')]
css=(w/'welcome.css').read_text()
camera=css[css.index('.intro {'):css.index('[data-phase=intro] :is')]
sheen=css[css.index('.sheen {'):css.index('#app-name {')]
(dist/'motion.css').write_text((w/'orb-renderer.css').read_text()+camera+sheen)
(dist/'orb.js').write_text((w/'orb-renderer.js').read_text().replace('@@ORB_FALLBACK@@','assets/orb.png'))
products = [
('classroom','Classroom','Study the lecture you just heard.', 'Turn your own slides into a quiz. Keep the original slide next to each answer so you can see where it came from.', '#91bef7',[
('review','Speed Review','Move through questions and explanations with the source slide close at hand. Bookmark the ones you want to revisit.'),
('practice','Practice exams','Work against the clock with the slide hidden, then go back through your answers.'),
('class-tools','Your classes','Organize lectures by course, track your progress and pair your iPhone with your Mac to take your library with you.')]),
('deck-tutor','Deck Tutor','Make every review count.', 'Prepare for the CBSE with a study plan built around your exam date and the decks you still need to cover.', '#b2acfa',[
('lesson','Slide reader','Listen to a lesson, add a note or ask archeus to explain a slide with references to your study material.'),
('today','Today and progress','See your exam countdown, resume your last deck and return to bookmarked slides or your notes.')]),
('omfs','OMFS','Know the anatomy. See the approach.', 'Explore oral and maxillofacial surgery by topic, from the landmarks of the mandible to perioperative care and trauma.', '#8edbfb',[
('shift','Today','Resume your last deck, bring over your lectures from Mac and ask archeus for an answer with slide citations.'),
('tmj','Illustrated lessons','Explore the temporomandibular joint alongside the original illustration and its source. Listen to the slide or ask a follow-up question.'),
('decks','Surgical library','Move between units, search across decks and see how much of each topic you’ve covered.')]),
('clinical','Clinical','Prepare for the patient ahead.', 'Bring your schedule, procedure checklists and chairside reference together for a day in clinic.', '#71d7cc',[
('library','Ask the attending','Ask a question by voice or text and get a response grounded in the procedure cards.'),
('procedures','Chairside checklists','Find a procedure by clinical area and review what to set up and the steps to follow.'),
('clinic-plan','Plan with Claude Duet','Draft an appointment plan in Claude Duet. Paste the formatted plan into Clinical or open its plan link to add procedures to your schedule.'),
('schedule','Clinic schedule','See the procedures on your calendar and open the reference you need for each appointment.')]),
('ortho','ORTHO','Explore orthodontics in depth.', 'A Mac study library covering growth, diagnosis and treatment planning across 12 units and 138 topics.', '#9ebdf5',[
('ortho-home','Daily study plan','Start a daily set or resume a unit. Track coverage, take notes and return to material through spaced review.'),
('ortho-topics','Topic browser','Browse related topics or search the full deck. Open a narrated lesson and consult the cited references.')]),
('residency','Residency','Find the right program for you.', 'Research OMFS programs, plan externships and interviews, and keep deadlines and application tasks in one place.', '#b6b5fc',[
('map','Program map','Explore programs by location and filter by four- or six-year track. Narrow the map to your own list.'),
('program-edit','Update from Claude Duet','Draft changes to your programs, deadlines, notes or tasks in Claude Duet. Import the update into Residency and review each change before applying it.'),
('compare','Side-by-side comparison','Compare training tracks, save notes and keep a checklist for the programs you’re considering.')])
]
def logo(key): return f'<img class="logo" src="assets/{key}.png" alt="" width="60" height="60">'
def device(file, label, hero=False, mac=False):
    kind='mac' if mac else 'phone'
    loading='fetchpriority="high"' if hero else 'loading="lazy"'
    return f'<div class="device {kind}"><div class="screen"><img src="assets/{file}.webp" alt="{label}" {loading}></div></div>'
def mac_tour(name,title,key,steps):
    buttons=''.join(f'<button type="button" data-shot="assets/{file}.webp" data-detail="{detail}" aria-pressed="{str(i==0).lower()}">{label}</button>' for i,(file,label,detail) in enumerate(steps))
    first,label,desc=steps[0]
    toolbar=''
    if key=='annotations':
        items = [('Explain',6),('High-yield?',7.6),('Flashcard',6.9),('Read',5),('Highlight',6.6),('Note',3.9)]
        actions = ''.join(f'<button type="button" style="flex-grow:{width}" data-tool="{label}">{label}</button>' for label,width in items)
        toolbar = f'<div class="tools" aria-label="Try the Deck Tutor selection tools" role="group">{actions}</div>'
        colors = [('yellow','#f6dd6d'),('peach','#f8b889'),('pink','#f2a6c5'),('mint','#a1ebc8'),('blue','#95d6ff'),('graphite','#333b4a')]
        swatches = ''.join(f'<button style="--color:{hexcode}" data-paper="{hexcode}" aria-label="{color} paper" aria-pressed="{str(color=="yellow").lower()}"></button>' for color,hexcode in colors)
        toolbar += f'<div class="sticky-editor" hidden><div class="paper-colors">{swatches}</div><textarea aria-label="Sample sticky note" spellcheck="false">Trace P → QRS → T before checking the labels.</textarea></div>'
    return f'''<section class="tour" data-name="{name}" id="{key}">
      <div class="wrap">
        <h2><span class="sheen">{title}</span></h2>
        <div class="segments" aria-label="{name} tools" role="group">{buttons}</div>
        <p aria-live="polite">{desc}</p>
        <div class="walkthrough">
        <button type="button" data-enlarge aria-label="Enlarge the {name} walkthrough">
          <span class="screen"><img loading="lazy" src="assets/{first}.webp" alt="{name} · {label}"></span>
        </button>
        {toolbar}
        </div>
      </div>
    </section>'''

markup = mac_tour("Deck Tutor on Mac","Make the slide your own.","annotations",[
    ("mac-select","Select text","Select any phrase in Deck Tutor to bring up its tools. Try a button below on the words “ventricular depolarization.”"),
    ("mac-mark","Highlight","Mark selected words in amber. For freehand highlighting, open the annotation tools and choose one of seven colors."),
    ("mac-note","Stickies","Keep reminders beside the diagram they refer to. Try changing the paper color or typing on the sample sticky below.")
])
audio = mac_tour("OMFS on Mac","Hear the moment behind the slide.","lecture",[
    ("mac-record","Record a lecture","Record and transcribe a lecture on your Mac. Each time you change slides, OMFS marks the time in the recording."),
    ("mac-audio","Review slides","Choose which slides to save from the transcript. Each one links to the passage it came from, so you can play that moment again.")
])
duo = '''<section class="duo" id="duo" aria-label="OMFS on iPhone Duo">
  <div class="duo-pin">
    <h2><span class="sheen">OMFS on iPhone Duo</span></h2>
    <div class="fold-space">
      <div class="fold-device" aria-hidden="true">
        <div class="panel right-panel"><div class="inside"></div></div>
        <div class="flap">
          <div class="panel left-panel"><div class="inside"></div></div>
          <div class="panel outside"><img loading="lazy" src="assets/duo-outer.webp" alt=""></div>
          <div class="flap-edge"></div>
        </div>
      </div>
    </div>
    <div class="segments" role="group" aria-label="Switch display">
      <button data-fold="0" aria-pressed="true">Folded</button>
      <button data-fold="1" aria-pressed="false">Unfolded</button>
    </div>
  </div>
</section>'''
sync = f'''<section id="pairing" class="sync">
    <div class="wrap">
    <h2><span class="sheen">Pick up where you left off.</span></h2>
    <p>Pair your Mac with the iOS app over Wi-Fi. Resume the same slide in OMFS or Deck Tutor, or the same quiz in Classroom. Clinical carries over your schedule and checklist progress. Residency keeps your programs, notes and tasks in sync.</p>
    <div class="together">
      {device("mac-resume","OMFS on Mac with a link to resume the TMJ lesson",mac=True)}
      {device("tmj","The same TMJ lesson open in OMFS on iPhone")}
    </div>
    </div>
</section>'''

links=''.join(f'<a href="#{key}">{logo(key)}<span>{name}</span></a>' for key,name,*_ in products)
platform_labels={'ios':'iOS','duo':'iPhone Duo','ipad':'iPadOS','mac':'macOS'}
def support(key):
    ids = ['mac'] if key=='ortho' else ['ios','duo'] + (['ipad'] if key in ('clinical','classroom','residency') else []) + ['mac']
    marks = []
    for platform in ids:
        label=platform_labels[platform]
        caption='<small>Made for</small>'+label if platform=='duo' else label
        marks.append(f'<li data-platform="{platform}"><img src="assets/device-{platform}.png" alt=""><span>{caption}</span></li>')
    return '<ul class="device-support" aria-label="Supported platforms">'+''.join(marks)+'</ul>'
sections=[]
for key,name,title,desc,color,screens in products:
    rows=''
    for i,(file,label,explain) in enumerate(screens):
        mark = '<img src="assets/claude-duet.png" width="29" height="29" alt="">' if file in ('clinic-plan','program-edit') else ''
        rows+=f'''<div class="choice">
        <button type="button" data-shot="assets/{file}.webp" aria-expanded="{str(i==0).lower()}" aria-controls="{key}-{i}">{mark}{label}</button>
        <div class="details" id="{key}-{i}"><div><p>{explain}</p></div></div>
        </div>'''
    first,label,_=screens[0]
    side='reversed' if key in ('deck-tutor','clinical','residency') else ''
    additional = {'deck-tutor':'<a href="#annotations">Slide tools</a>', 'omfs':'<a href="#lecture">Lecture recording</a><a href="#duo">iPhone Duo</a>'}.get(key,'')
    sections.append(f'''<section id="{key}" class="app {side} {'desktop' if key=='ortho' else ''}" style="--tint:{color}" data-name="{name}" aria-label="{name}">
     <div class="app-content wrap">
      <div class="app-intro">
       <h2>{logo(key)}{name}</h2>
       <h3><span class="sheen">{title}</span></h3>
       <p>{desc}</p>
       {support(key)}
       <div class="choices">{rows}</div>
       <div class="app-actions"><button type="button" class="pill quiet" data-download="{key}">Download options</button>{additional}</div>
      </div>
      <div class="display">
       <button type="button" class="show-screen" data-enlarge aria-label="Enlarge {name} preview">
        {device(first, name + ' · '+label+' sample screen', mac=key=='ortho')}
        <span class="expand" aria-hidden="true"><svg viewBox="0 0 24 24"><path d="M4 9V4h5m6 0h5v5m0 6v5h-5M9 20H4v-5"/></svg></span>
       </button>
      </div>
     </div>
    </section>''')
    if key=='deck-tutor': sections.append(markup)
    if key=='omfs': sections.extend((audio,duo))
options=''.join(f'<option value="{key}">{name}</option>' for key,name,*_ in products)
plans={
    'classroom':(6, 'Lecture quizzes & practice exams'),
    'deck-tutor':(12, 'CBSE study & slide tools'),
    'omfs':(14, 'Surgical study & recorded lectures'),
    'clinical':(9, 'Chairside reference & scheduling'),
    'ortho':(12, 'Orthodontic study for Mac'),
    'residency':(7, 'Programs, interviews & deadlines')
}
items=''
for key,name,_,_,color,_ in products:
    price,caption=plans[key]
    items+=f'''<label class="app-pick" style="--tint:{color}">
      {logo(key)}
      <span><strong>{name}</strong><small>{caption}</small></span>
      <b>${price}<small>/mo</small></b>
      <input type="checkbox" value="{key}" data-price="{price*100}" aria-label="{name}, {price} dollars per month">
    </label>'''
accounts=(w/'account-pages.html').read_text().replace('@@ROWS@@',items)
commands={
 'classroom': 'Start speed review in archeus Classroom.',
 'deck-tutor': 'Explain this slide in archeus Deck Tutor.',
 'omfs': 'Summarize my last lecture in archeus OMFS.',
 'clinical': 'Ask the attending in archeus Clinical.',
 'residency': 'What’s my next deadline in archeus residency?'
}
siri=''.join(f'<button type="button" data-command="{commands[key]}" aria-pressed="{str(key=="classroom").lower()}">{name}</button>' for key,name,*_ in products if key in commands)
page=f'''<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<meta name="theme-color" content="#080a10">
<title>archeus · Apps for dental study and practice</title>
<meta name="description" content="Explore six archeus apps for dental school, CBSE preparation, surgical and orthodontic study, clinic and residency planning.">
<link rel="icon" type="image/png" href="assets/orb.png">
<link rel="preload" href="assets/FKGroteskTrial-Regular.otf" as="font" type="font/otf" crossorigin>
<link rel="stylesheet" href="motion.css">
<link rel="stylesheet" href="site.css">
<link rel="stylesheet" href="account.css">
<script defer src="orb.js"></script>
<script defer src="download-links.js"></script>
<script defer src="site.js"></script>
<script defer src="account.js"></script>
</head>
<body id="top" data-hosted>
<header>
 <nav class="wrap">
   <a href="#top" class="wordmark"><span id="orb"></span>archeus</a>
   <button type="button" id="app-menu" aria-expanded="false" aria-controls="navigation">Apps <i></i></button>
   <a class="wide-link" href="#ask">Ask archeus</a>
   <button type="button" class="wide-link" data-download="">Downloads</button>
   <a class="account-link" href="#sign-in" data-profile>Sign in</a>
   <a class="pill bright start-link" href="#get-started">Get started</a>
   <div id="navigation" hidden>{links}<a href="#duo">iPhone Duo</a><a href="#pairing">Pairing</a><a href="#siri">Siri</a><a class="compact-link" href="#ask">Ask archeus</a><button class="compact-link" data-download="">Downloads</button><a class="compact-profile" href="#sign-in" data-profile>Sign in</a></div>
 </nav>
</header>
<main id="overview">
 <section class="hero">
 {intro}
 <button id="skip" class="pill quiet" type="button" hidden>Skip intro</button>
 <div class="wrap opening">
  <div class="hero-copy">
    <h1><span class="sheen">From classroom<br>to clinic.</span></h1>
    <p>Six apps for dental training, from your first anatomy lecture to your residency application.</p>
    <div class="hero-actions">
      <a class="pill bright" href="#apps">Explore the apps</a>
      <button type="button" id="replay"><span class="play" aria-hidden="true"></span>Play intro</button>
    </div>
  </div>
  <div class="pair">
    <a class="rear" href="#omfs" aria-label="Explore OMFS">{device('decks','OMFS surgical library', True)}</a>
    <a class="front" href="#clinical" aria-label="Explore Clinical">{device('library','Clinical procedure library', True)}</a>
  </div>
 </div>
 </section>
 <div class="dock wrap" id="apps" aria-label="Choose an app">{links}</div>
 { (w/'film-section.html').read_text() if (w/'film-section.html').exists() else '' }
 <div class="collection">{''.join(sections)}</div>
 {sync}
 <section class="voice" id="siri">
   <div class="siri-light" aria-hidden="true"><div></div></div>
   <div class="wrap">
   <h2><button class="wake-siri" type="button" aria-label="Replay the Siri glow"><span class="siri-mark" aria-hidden="true"></span>Ask Siri</button></h2>
   <p class="command headline-ink" aria-live="polite">“Start speed review in archeus Classroom.”</p>
   <div class="commands" role="group" aria-label="Siri examples by app">{siri}</div>
   </div>
 </section>
</main>
{accounts}
<footer class="wrap">
  <a href="#top" class="wordmark">archeus</a>
  <a href="#get-started">Get started</a><button type="button" data-download="">Downloads</button><a href="#top">Back to top</a>
</footer>
<dialog id="viewer" aria-labelledby="caption">
  <button class="close" type="button" aria-label="Close preview">×</button>
  <div class="zoom-box"><div class="preview-surface">
    <img id="zoom" alt="" tabindex="0" role="button" aria-label="Magnify preview" aria-pressed="false">
    <div id="sticky-copy" hidden aria-hidden="true"></div>
  </div></div>
  <div class="pager">
    <button id="prev" aria-label="Previous screen" type="button">‹</button>
    <div><strong id="caption" aria-live="polite"></strong><small>Sample content</small></div>
    <button id="next" aria-label="Next screen" type="button">›</button>
  </div>
</dialog>
<dialog id="downloads" aria-labelledby="download-title">
  <button class="close" type="button" aria-label="Close downloads">×</button>
  <h2 id="download-title">Downloads</h2>
  <div class="select-app"><img id="chosen-icon" class="logo" alt=""><select id="chosen" aria-label="Choose an app">{options}</select><i></i></div>
  <div id="platforms" aria-live="polite"></div>
  <a class="pill bright" id="preview-link" href="#classroom">Explore Classroom</a>
  <a class="text-action" id="add-to-plan" href="#get-started">Add to plan</a>
</dialog>
</body>
</html>'''
(dist/'index.html').write_text(page)
