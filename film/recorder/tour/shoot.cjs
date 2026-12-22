// Records one scene of the Deck Tutor tour from the real app on an exact 30 fps clock (see ../shoot.cjs for the method):
// timers and requestAnimationFrame run on a stepped clock and every CSS animation is held to film time.
// Usage: node shoot.cjs --scene teach [--dsf 3] [--every 1] [--out dir]
const {boot} = require('./boot.cjs');
// A frame, drawn twice when the page is changing a lot: under load Chrome can leave a tile black in the first (see holes.py)
let lastSize = 0;
const settled = async page => { const shot = () => page.screenshot({type: 'jpeg', quality: 95}); let a = await shot();
  if (Math.abs(a.length - lastSize) > lastSize * .01) { for (let k = 0; k < 6; k++) { await new Promise(r => setTimeout(r, 120)); const b = await shot(), same = b.equals(a); a = b; if (same) break; } }
  lastSize = a.length; return a; };
const fs = require('node:fs');
const {execFileSync} = require('node:child_process');
const arg = (n, d) => { const i = process.argv.indexOf('--' + n); return i < 0 ? d : process.argv[i + 1]; };
const SCENE = arg('scene'), DSF = +arg('dsf', 3), EVERY = +arg('every', 1), FPS = 30;
const OUT = arg('out', __dirname + '/frames/' + SCENE);
// --hold <file>: after the scene, keep the app running for the iPhone sync and take commands appended to <file>, one a line:
// `js <code>` (its result goes to <file>.out), `shot <png>` (a still of the page), `quit`. The clock runs freely meanwhile.
const HOLD = arg('hold', null);
const clamp = (v, a = 0, b = 1) => Math.min(b, Math.max(a, v));
const mix = (a, b, t) => a + (b - a) * t;
const ease = t => { t = clamp(t); return t * t * t * (t * (6 * t - 15) + 10); };
const prog = (t, a, b) => clamp((t - a) / (b - a));
const center = r => [r[0] + r[2] / 2, r[1] + r[3] / 2];

// A scene: setup (off camera), then a timeline of cursor glides, clicks, typing and calls, in scene seconds.
// Glide: {t0, t1, to: [x, y] | async () => [x, y], arc} moves the cursor; the cursor shows from `show` to `hide`.
const SCENES = {
  home: {dur: 6.6, show: [1.2, 4.75],
    setup: async ({ev, run}) => { await ev(`goHome()`); await run(1500); },
    steps: [
      {glide: {t0: 1.25, t1: 1.95, from: [700, 330], to: 'search', arc: 18}},
      {at: 2.0, click: 'search'},
      {at: 2.3, type: 'right shift', rate: .072, caret: '#hsInput'},
      {glide: {t0: 3.45, t1: 4.1, to: 'hit', arc: 10}},
      {at: 4.2, click: 'hit'},
    ],
    where: {search: async ({rect}) => { const r = await rect('#hsInput'); return [r[0] + 120, r[1] + r[3] / 2]; },
            hit: async ({rect}) => center(await rect('#hsList .hsrow'))}},
  teach: {dur: 8.0, show: [0.15, 1.45], voice: true,
    setup: async ({ev, run}) => { await ev(`go(4)`); await run(1500); },
    steps: [{glide: {t0: .2, t1: .85, from: [720, 640], to: 'play', arc: 16}}, {at: .95, click: 'play'}],
    where: {play: async ({rect}) => center(await rect('#btnPlay'))}},
  zoom: {dur: 5.8, show: [0.1, 4.3],
    setup: async ({ev, run}) => { await ev(`go(1)`); await run(1500); },
    steps: [{glide: {t0: .15, t1: .75, from: [640, 560], to: 'fig', arc: 20}}, {at: .85, click: 'fig'},
            {glide: {t0: 1.45, t1: 2.0, to: 'pen', arc: 14}}, {at: 2.1, click: 'pen'},
            {glide: {t0: 2.25, t1: 2.5, to: 'yellow', arc: 4}}, {at: 2.55, click: 'yellow'},
            {glide: {t0: 2.7, t1: 3.1, to: 'ink0', arc: 8}},
            {at: 3.15, draw: 'ink', until: 4.05}],
    where: {fig: async ({rect}) => { const r = await rect('#stage img'); return [r[0] + r[2] * .56, r[1] + r[3] * .45]; },
            pen: async ({page}) => page.evaluate(() => { const b = [...document.querySelectorAll('.atool[data-tool=pen]')].find(e => e.offsetParent); const r = b.getBoundingClientRect(); return [r.x + r.width / 2, r.y + r.height / 2]; }),
            yellow: async ({page}) => page.evaluate(() => { const b = [...document.querySelectorAll('.aswatch[data-c="#FFD84D"]')].find(e => e.offsetParent); const r = b.getBoundingClientRect(); return [r.x + r.width / 2, r.y + r.height / 2]; }),
            ink0: async ctx => (await ctx.inkPath())[0]}},
  recall: {dur: 5.4, show: [0.1, 4.0],
    setup: async ({ev, run}) => { await ev(`go(4)`); await run(1500); },
    steps: [{glide: {t0: .15, t1: .7, from: [760, 560], to: 'quiz', arc: 14}}, {at: .8, click: 'quiz'},
            {glide: {t0: 1.4, t1: 2.05, to: 'reveal', arc: 22}}, {at: 2.15, click: 'reveal'},
            {glide: {t0: 2.8, t1: 3.35, to: 'got', arc: 12}}, {at: 3.45, click: 'got'}],
    where: {quiz: async ({rect}) => center(await rect('#btnQuiz')), reveal: async ({rect}) => center(await rect('#qzReveal')), got: async ({rect}) => center(await rect('#qzGot'))}},
  systems: {dur: 4.2, show: [0.1, 3.4],
    setup: async ({ev, run}) => { for (const i of [0, 1, 2, 3, 4, 6]) { await ev(`go(${i})`); await run(1400); } await ev(`go(4)`); await run(1500); },
    steps: [{glide: {t0: .15, t1: .7, from: [700, 420], to: 'sys', arc: 18}}, {at: .8, click: 'sys'},
            {glide: {t0: 1.9, t1: 2.7, to: 'card', arc: 30}}],
    where: {sys: async ({rect}) => center(await rect('#btnSys')),
            card: async ({page}) => page.evaluate(() => { const c = document.querySelectorAll('.syscard')[1]; const r = c.getBoundingClientRect(); return [r.x + r.width * .55, r.y + r.height * .55]; })}},
  // The film's opening, on systems.py's deck: every system the app covers, then into one of them.
  library: {dur: 6.8, show: [0.2, 5.5],
    setup: async ({ev, run}) => { for (const i of [0, 1, 2, 3, 6, 7, 9, 12, 13, 18, 21, 24, 36, 39, 42]) { await ev(`go(${i})`); await run(1400); }
      await ev('go(0)'); await run(1200); await ev('openSys()'); await run(1500); await ev("document.activeElement && document.activeElement.blur()"); },
    steps: [
      {glide: {t0: .25, t1: 1.5, from: [980, 660], to: 'mid', arc: 10}},
      {at: 1.2, scroll: '#sysGrid', until: 3.0, by: 'end'},
      {at: 3.2, scroll: '#sysGrid', until: 4.2, by: 'start'},
      {glide: {t0: 4.25, t1: 4.95, to: 'card', arc: 18}}, {at: 5.1, click: 'card'}],
    where: {mid: async () => [760, 470], card: async ({page}) => page.evaluate(() => { const r = document.querySelector('.syscard').getBoundingClientRect(); return [r.x + r.width * .5, r.y + r.height * .5]; })}},
  // Select a line, press High-yield?, and the assistant answers from the slide. The answer is scripted; the app draws it.
  highyield: {dur: 10.0, show: [0.2, 3.6],
    setup: async ({ev, run}) => { await ev('go(0)'); await run(1600); },
    steps: [
      {glide: {t0: .25, t1: .85, from: [520, 640], to: 'a', arc: 8}},
      {at: .95, draw: 'line', until: 1.85},
      {glide: {t0: 2.2, t1: 2.85, to: 'hy', arc: 10}}, {at: 3.0, click: 'hy'},
      {at: 4.1, reply: {source: {n: 1, src: 'deck', i: 0, key: 'sys-00-0', title: 'Aortic stenosis', unit: 'Cardiovascular', nums: []},
        text: '**Yes, high-yield.** This is how boards describe **aortic stenosis**. [S1]\n\n'
            + '**The testable point:** as it gets worse, the murmur **peaks later** and **S2 gets softer**. [S1]\n\n'
            + '**The trap:** louder does not mean more severe. Go by the **timing**, not the volume. [S1]'}, gap: .075}],
    paths: {line: async ({page}) => page.evaluate(() => { const li = [...document.querySelectorAll('#stage .fact')].find(e => /later peak/.test(e.textContent));
        const w = document.createTreeWalker(li, NodeFilter.SHOW_TEXT), ns = []; while (w.nextNode()) if (w.currentNode.data.trim().length > 2) ns.push(w.currentNode);
        const g = document.createRange(); g.setStart(ns[0], 0); g.setEnd(ns[ns.length - 1], ns[ns.length - 1].data.length); const rr = [...g.getClientRects()], a = rr[0], z = rr[rr.length - 1];
        return [[a.left + 1, a.top + a.height / 2], [z.right - 1, z.top + z.height / 2]]; })},
    where: {a: async ctx => (await ctx.path('line'))[0], hy: async ({rect}) => center(await rect('.cam-selbtn[data-act="hy"]'))}},
  notes: {dur: 5.0, show: [0.1, 1.15],
    setup: async ({ev, run}) => { await ev(`go(4)`); await run(1500); },
    steps: [{glide: {t0: .15, t1: .7, from: [760, 420], to: 'notes', arc: 16}}, {at: .8, click: 'notes'},
            {at: 1.45, type: 'Right shift = O₂ unloads to the tissues.', rate: .052, caret: 'note'}],
    where: {notes: async ({rect}) => center(await rect('#btnNotes'))}},
};

(async () => {
  const S = SCENES[SCENE]; if (!S) throw new Error('no scene ' + SCENE);
  fs.rmSync(OUT, {recursive: true, force: true}); fs.mkdirSync(OUT, {recursive: true});
  const b = await boot({width: 1280, height: 800, dsf: DSF, fakeClock: true, voice: !!S.voice});
  const {page} = b;
  const ev = s => page.evaluate(s);
  const now = await page.evaluate(() => Date.now()); await page.clock.pauseAt(now + 2500);
  const run = ms => page.clock.runFor(ms);
  const rect = sel => page.evaluate(s => { const e = document.querySelector(s); if (!e) return null; const r = e.getBoundingClientRect(); return [r.x, r.y, r.width, r.height].map(v => +v.toFixed(1)); }, sel);
  try {
    // the sample deck is the app's main deck; give it the sample's own name, and silent Teach (no voice in a film)
    await ev(`DECKS[0].name='${process.env.FILM_DECK || 'Physiology Review'}'; PREF.set('narration','${S.voice ? 'voice' : 'silent'}'); setExamDate('2027-01-22')`);
    await run(6000);   // let the "exam date set" toast go before anything is filmed
    const ctx = {page, ev, run, rect};
    let inkPts = null;
    ctx.inkPath = async () => { if (inkPts) return inkPts;
      const r = await rect('#zoomImg'); const k = r[2] / 940, X = v => r[0] + (110 + 96 + v * 3.55) * k, Y = p => r[1] + (9.46 + 452 - p * 2.42) * k;
      const c = [X(65), Y(137.5)], rx = 46 * k, ry = 38 * k; inkPts = [];
      for (let i = 0; i <= 44; i++) { const a = -2.2 + i / 44 * Math.PI * 2.15; inkPts.push([c[0] + Math.cos(a) * rx * (1 + .05 * Math.sin(i / 5)), c[1] + Math.sin(a) * ry]); }
      return inkPts; };
    const paths = {}; ctx.path = async n => paths[n] || (paths[n] = n === 'ink' ? await ctx.inkPath() : await S.paths[n](ctx));
    // the app's passing reminder would sit over the slide
    await page.addStyleTag({content: '#remember{display:none!important}'});
    await S.setup(ctx);
    await page.evaluate(() => {
      const st = document.createElement('style');
      st.textContent = 'html,body,body *{cursor:none!important;caret-color:transparent!important}'
        + '#film-cursor{position:fixed;left:0;top:0;z-index:2147483646;pointer-events:none;width:21px;height:30px;opacity:0;transform-origin:3px 2px;filter:drop-shadow(0 1.5px 2.5px rgba(0,0,0,.55))}'
        + '#film-caret{position:fixed;left:0;top:0;z-index:2147483645;pointer-events:none;width:1.5px;border-radius:1px;background:#8fdcff;display:none}';
      document.head.append(st);
      const cur = document.createElement('div'); cur.id = 'film-cursor';
      cur.innerHTML = '<svg xmlns="http://www.w3.org/2000/svg" width="21" height="30" viewBox="0 0 21 30"><path d="M3 2v21.2l5.1-4.9 4.1 8.6 3.6-1.7-4.1-8.4h7.1z" fill="#0b0d12" stroke="#fff" stroke-width="1.5" stroke-linejoin="round"/></svg>';
      const car = document.createElement('div'); car.id = 'film-caret'; document.body.append(cur, car);
      const seen = new WeakMap(), done = new WeakSet(); let first = true;
      window.__sync = t => {
        for (const a of document.getAnimations()) {
          if (done.has(a)) continue;
          let o = seen.get(a);
          if (o === undefined) { o = first && typeof a.currentTime === 'number' ? a.currentTime - t : -t; seen.set(a, o); }
          try { a.pause(); const end = a.effect ? a.effect.getComputedTiming().endTime : Infinity;
            if (isFinite(end) && o + t >= end) { done.add(a); a.finish(); } else a.currentTime = o + t; } catch (e) {}
        }
        first = false;
      };
      const meas = document.createElement('canvas').getContext('2d');
      window.__paint = ({cx, cy, ca, press, caret, t}) => {
        cur.style.opacity = String(ca);
        cur.style.transform = 'translate(' + (cx - 3).toFixed(2) + 'px,' + (cy - 2).toFixed(2) + 'px) scale(' + (press ? .88 : 1) + ')';
        let box = null, col = '#8fdcff';
        if (caret && caret !== 'note') { const el = document.querySelector(caret); if (el) { const r = el.getBoundingClientRect(), cs = getComputedStyle(el);
          meas.font = cs.fontWeight + ' ' + cs.fontSize + ' ' + cs.fontFamily; const lh = parseFloat(cs.fontSize) * 1.25;
          box = [r.x + parseFloat(cs.paddingLeft) + meas.measureText(el.value).width + 1, r.y + (r.height - lh) / 2, lh]; } }
        if (caret === 'note') { const sel = getSelection(); if (sel.rangeCount) { const rr = sel.getRangeAt(0).getClientRects(); const r = rr[rr.length - 1] || sel.getRangeAt(0).getBoundingClientRect();
          if (r && r.height) box = [r.right + .5, r.y, r.height]; } col = '#cfe9ff'; }
        const on = box && (window.__typing || Math.floor(t * 1.9) % 2 === 0);
        car.style.display = on ? 'block' : 'none';
        if (box) { car.style.transform = 'translate(' + box[0].toFixed(2) + 'px,' + box[1].toFixed(2) + 'px)'; car.style.height = box[2].toFixed(2) + 'px'; car.style.background = col; }
      };
    });
    await run(300);
    let lens = {};
    if (S.voice) {
      // The slide's lines, rendered by the app's server with the Mac's Siri voice. The helper writes CAF, which
      // the app's WebKit plays but headless Chrome cannot decode, so each clip's length comes from afinfo, and a
      // WAV copy goes to the soundtrack. In the page each clip then "plays" on the film clock: the karaoke paces
      // itself on the clip's length and 'ended' fires that many film milliseconds later, as it does live.
      const segs = await page.evaluate(() => segsOf(SLIDES[idx]).map(x => x.text));
      // FILM_VOICE: a folder holding voice-0.caf, voice-1.caf … of an earlier take of the same lines, so a new recording
      // needs no Siri voice on hand
      if (process.env.FILM_VOICE) await page.route('**/tts?*', (r, q) => { const n = segs.indexOf(new URL(q.url()).searchParams.get('t'));
        return n < 0 ? r.abort() : r.fulfill({contentType: 'audio/x-caf', body: fs.readFileSync(process.env.FILM_VOICE + '/voice-' + n + '.caf')}); });
      fs.mkdirSync(OUT, {recursive: true});
      for (let n = 0; n < segs.length; n++) {
        const b64 = await page.evaluate(async text => { const r = await fetch('/tts?t=' + encodeURIComponent(text) + '&r=' + TTS_RATE);
          const u = new Uint8Array(await r.arrayBuffer()); let s = ''; for (let i = 0; i < u.length; i += 32768) s += String.fromCharCode(...u.subarray(i, i + 32768)); return btoa(s); }, segs[n]);
        const caf = OUT + '/voice-' + n + '.caf', wav = 'voice-' + n + '.wav';
        fs.writeFileSync(caf, Buffer.from(b64, 'base64'));
        execFileSync('afconvert', ['-f', 'WAVE', '-d', 'LEI16', caf, OUT + '/' + wav]);
        const ms = 1000 * +execFileSync('afinfo', [caf]).toString().match(/estimated duration: ([\d.]+)/)[1];
        if (!(ms > 0)) throw new Error('no length for ' + segs[n]);
        lens[segs[n]] = {ms, file: wav};
      }
      await page.evaluate(lens => {
        window.__clipsNew = []; const durs = {}, orig = ttsGet;
        ttsGet = t => orig(t).then(v => { const L = lens[t]; if (!L) return v; durs[v.url] = {dur: L.ms, text: t}; return {url: v.url, dur: L.ms}; });
        const play0 = HTMLMediaElement.prototype.play;
        HTMLMediaElement.prototype.play = function () { const d = durs[this.src]; if (!d) return play0.call(this);
          const a = this; window.__clipsNew.push(d); setTimeout(() => a.dispatchEvent(new Event('ended')), d.dur); return Promise.resolve(); };
      }, lens);
    }
    // resolve the timeline
    const steps = S.steps.map(s => Object.assign({}, s));
    const typing = steps.filter(s => s.type).map(s => { const ts = []; let k = s.at; for (let i = 0; i < s.type.length; i++) { k += s.type[i] === ' ' ? s.rate * 1.5 : s.rate * (1 + .3 * ((i * 7) % 5) / 4); ts.push(k); } return Object.assign(s, {ts, i: 0}); });
    const pos = {}; const where = async k => { if (typeof k !== 'string') return k; if (!pos[k]) pos[k] = await S.where[k](ctx); return pos[k]; };
    let cx = 640, cy = 400, ca = 0, lastMouse = [-1, -1], caret = null, drawing = null, pressUntil = -1;
    const fired = new Set();
    const total = Math.round(S.dur * FPS), t0 = Date.now(); let fakeMs = 0;
    const log = {scene: SCENE, dur: S.dur, events: []};
    for (let i = 0; i <= total; i++) {
      const t = i / FPS;
      const target = Math.round(i * 1000 / FPS); if (target > fakeMs) { await run(target - fakeMs); fakeMs = target; }
      // cursor glides
      for (const s of steps) if (s.glide) { const g = s.glide;
        if (t >= g.t0 - .001 && !g.a) { g.a = g.from ? await where(g.from) : [cx, cy]; g.b = await where(g.to); }
        if (g.a && t <= g.t1 + 1 / FPS) { const k = ease(prog(t, g.t0, g.t1)); cx = mix(g.a[0], g.b[0], k); cy = mix(g.a[1], g.b[1], k) - Math.sin(k * Math.PI) * (g.arc || 0); } }
      ca = S.show ? prog(t, S.show[0], S.show[0] + .2) * (1 - prog(t, S.show[1] - .22, S.show[1])) : 0;
      // ink: the pen follows the path with the button held
      if (drawing) { const k = clamp(prog(t, drawing.at, drawing.until)); const pts = drawing.pts, j = k * (pts.length - 1), a = Math.floor(j), f = j - a, b2 = Math.min(pts.length - 1, a + 1);
        cx = mix(pts[a][0], pts[b2][0], f); cy = mix(pts[a][1], pts[b2][1], f);
        await page.mouse.move(cx, cy, {steps: 2}); lastMouse = [cx, cy];
        if (k >= 1) { await page.mouse.up(); drawing = null; log.events.push(['inkEnd', t]); } }
      else if (ca > 0 && (Math.abs(cx - lastMouse[0]) > .2 || Math.abs(cy - lastMouse[1]) > .2)) { await page.mouse.move(cx, cy); lastMouse = [cx, cy]; }
      for (const s of steps) { if (s.at === undefined || fired.has(s) || t < s.at - .001) continue;
        if (s.click) { fired.add(s); const p = await where(s.click); cx = p[0]; cy = p[1]; await page.mouse.move(cx, cy); await page.mouse.click(cx, cy); pressUntil = t + .12; log.events.push(['click', s.click, t, p]); }
        if (s.draw) { fired.add(s); const pts = await ctx.path(s.draw); await page.mouse.move(pts[0][0], pts[0][1]); await page.mouse.down(); drawing = {at: s.at, until: s.until, pts}; log.events.push(['ink', t]); }
        if (s.scroll) { const k = ease(prog(t, s.at, s.until)); if (k >= 1) fired.add(s);
          await page.evaluate(([q, k, by, first]) => { let e = document.querySelector(q); while (e && e.scrollHeight <= e.clientHeight + 2) e = e.parentElement; if (!e) return;
            if (first) e.__from = e.scrollTop; const to = by === 'end' ? e.scrollHeight - e.clientHeight : 0; e.style.scrollBehavior = 'auto'; e.scrollTop = e.__from + (to - e.__from) * k; }, [s.scroll, k, s.by, !s.began]); s.began = true; }
        if (s.reply) { const toks = s.reply.text.match(/\*\*[^*]+\*\*[.,:]?\s*|\[S1\]\s*|\S+\s*/g);   // word groups, never splitting a **term** or a [S1]
          if (!s.began) { s.began = true; s.j = 0; await page.evaluate(src => { window.__emit = (e, v) => window.__filmReply.enqueue(new TextEncoder().encode('event: ' + e + '\ndata: ' + JSON.stringify(v) + '\n\n'));
            window.__emit('cites', [src]); window.__emit('ground', {outside: 0, weak: false}); }, s.reply.source); }
          const now = []; while (s.j < toks.length && t >= s.at + .1 + s.j * s.gap) now.push(toks[s.j++]);
          if (now.length) await page.evaluate(l => l.forEach(c => window.__emit('delta', {t: c})), now);
          if (s.j >= toks.length && t >= s.at + .25 + toks.length * s.gap) { fired.add(s); await page.evaluate(() => { window.__emit('done', {reason: 'ok', answered: true, cited: []}); window.__filmReply.close(); }); log.events.push(['replied', t]); } }
        if (s.type) { caret = s.caret; let typed = false; while (s.i < s.ts.length && t >= s.ts[s.i]) { await page.keyboard.insertText(s.type[s.i]); s.i++; typed = true; }
          await page.evaluate(v => { window.__typing = v; }, typed || (s.i > 0 && s.i < s.ts.length)); if (s.i >= s.ts.length) { fired.add(s); log.events.push(['typed', t]); await page.evaluate(() => { window.__typing = false; }); } } }
      await page.evaluate(a => { window.__paint(a); window.__sync(a.t * 1000); }, {cx, cy, ca, press: t < pressUntil, caret, t});
      if (S.voice) for (const c of await page.evaluate(() => window.__clipsNew.splice(0))) log.events.push(['voice', t, c.text, c.dur]);
      if (i % EVERY === 0) fs.writeFileSync(OUT + '/' + String(i).padStart(5, '0') + '.jpg', await settled(page));
      if (i % 60 === 0) console.log(SCENE, 'frame', i, 'of', total, ((Date.now() - t0) / 1000).toFixed(0) + 's');
    }
    log.pos = pos; log.stage = await rect('#stage');
    for (const e of log.events) if (e[0] === 'voice') e.push(lens[e[2]].file);   // the clip each line played
    fs.writeFileSync(OUT + '/scene.json', JSON.stringify(log, null, 1));
    console.log(JSON.stringify(log));
    if (HOLD) {
      await page.evaluate(() => window.__paint({cx: 0, cy: 0, ca: 0, press: false, caret: null, t: 0}));
      await page.clock.resume();
      fs.writeFileSync(HOLD + '.out', 'ready\n');
      for (let done = 0; ;) {
        const lines = fs.existsSync(HOLD) ? fs.readFileSync(HOLD, 'utf8').split('\n') : [];
        let quit = false;
        while (done < lines.length - 1) {
          const L = lines[done++]; const sp = L.indexOf(' '), cmd = sp < 0 ? L : L.slice(0, sp), rest = sp < 0 ? '' : L.slice(sp + 1);
          let out;
          try {
            if (cmd === 'js') out = JSON.stringify(await page.evaluate(rest));
            else if (cmd === 'shot') { await page.screenshot({path: rest, type: 'png'}); out = 'shot ' + rest; }
            else if (cmd === 'quit') { quit = true; out = 'bye'; }
            else out = 'unknown ' + cmd;
          } catch (e) { out = 'error ' + String(e.message).slice(0, 300); }
          fs.appendFileSync(HOLD + '.out', out + '\n');
        }
        if (quit) break;
        await new Promise(r => setTimeout(r, 250));
      }
    }
  } finally { await Promise.race([b.close(), new Promise(r => setTimeout(r, 6000))]); }   // a browser that will not close does not hold the recording up
  process.exit(0);
})().catch(e => { console.error(String(e.stack || e).slice(0, 1800)); process.exit(1); });
