// Records one scene of the OMFS part of the journey film from the real app on an exact 30 fps clock (the method of
// ../tour/shoot.cjs): timers and requestAnimationFrame run on a stepped clock, every CSS animation is held to film time,
// and the lecture recorder's fake (serve.py) runs on the same film time.
// Usage: OMFS_FILM_DIR=... LECTURE_FAKE_DIR=... node shoot.cjs --scene home [--dsf 3] [--every 1] [--out dir]
const {boot} = require('./boot.cjs');
// A frame, drawn twice when the page is changing a lot: under load Chrome can leave a tile black in the first (see holes.py)
let lastSize = 0;
const settled = async page => { const shot = () => page.screenshot({type: 'jpeg', quality: 95}); let a = await shot();
  if (Math.abs(a.length - lastSize) > lastSize * .01) { for (let k = 0; k < 6; k++) { await new Promise(r => setTimeout(r, 120)); const b = await shot(), same = b.equals(a); a = b; if (same) break; } }
  lastSize = a.length; return a; };
const fs = require('node:fs');
const arg = (n, d) => { const i = process.argv.indexOf('--' + n); return i < 0 ? d : process.argv[i + 1]; };
const SCENE = arg('scene'), DSF = +arg('dsf', 3), EVERY = +arg('every', 1), FPS = 30;
const OUT = arg('out', process.env.OMFS_FILM_DIR + '/frames/' + SCENE);
// --hold <file>: after the scene, keep the app running for the iPhone sync and take commands appended to <file>, one a line:
// `js <code>` (its result goes to <file>.out), `shot <png>` (a still of the page), `quit`. The clock runs freely meanwhile.
const HOLD = arg('hold', null);
const clamp = (v, a = 0, b = 1) => Math.min(b, Math.max(a, v));
const mix = (a, b, t) => a + (b - a) * t;
const ease = t => { t = clamp(t); return t * t * t * (t * (6 * t - 15) + 10); };
const prog = (t, a, b) => clamp((t - a) / (b - a));
const center = r => [r[0] + r[2] / 2, r[1] + r[3] / 2];
const IAN = 'The Inferior Alveolar Nerve in Mandibular Surgery';
const openIAN = async ({ev, run}) => { await ev(`enterDeck(SLIDES.findIndex(s => s.title === ${JSON.stringify(IAN)}))`); await run(9000); };   // long enough for the first-open shortcut hint to leave

// A scene: setup (off camera), then a timeline of cursor glides, clicks, typing and calls, in scene seconds.
const TIMING = 'Timing the Repair — Watch, Refer, or Operate';
const SCENES = {
  ask: {dur: 12.0, show: [0.1, 11.0],   // a question from clinic, answered from the library, and its source opened
    setup: openIAN,
    steps: [
      {glide: {t0: .15, t1: .75, from: [820, 560], to: 'orb', arc: 14}}, {at: .85, click: 'orb'},
      {at: 1.7, type: 'Still numb 3 months after a wisdom tooth. What now?', rate: .038, caret: '#cslIn'},
      {glide: {t0: 3.9, t1: 4.35, to: 'send', arc: 8}}, {at: 4.45, click: 'send'},
      {at: 5.0, reply: {find: TIMING, gap: .085, text: '**Refer for microsurgery now.** [S1] No improvement by **3 months** usually means little will come back on its own. [S1] Repair at **3 to 4 months** does better than waiting. [S1]'}},
      {glide: {t0: 8.7, t1: 9.35, to: 'source', arc: 12}}, {at: 9.5, click: 'source'},
    ],
    where: {orb: async ({rect}) => center(await rect('#orbTap')), send: async ({rect}) => center(await rect('#cslSend')),
            source: async ({page}) => page.evaluate(() => { const e = [...document.querySelectorAll('#cslBody *')].filter(e => e.offsetParent && /Timing the Repair/.test(e.textContent)).pop(); const r = e.getBoundingClientRect(); return [r.x + Math.min(90, r.width / 2), r.y + r.height / 2]; })}},
  home: {dur: 6.4, show: [0.9, 5.4],
    setup: async ({run}) => { await run(2500); },
    steps: [
      {glide: {t0: 0.95, t1: 1.65, from: [760, 420], to: 'search', arc: 18}},
      {at: 1.75, click: 'search'},
      {at: 2.05, type: 'nerve in mandibular surgery', rate: .052, caret: '#hsInput', join: [9, 11]},   // "man" lands at once: the search's highlighter breaks its own <mark> tags on a lone "m" or "ma"
      {glide: {t0: 4.0, t1: 4.65, to: 'hit', arc: 10}},
      {at: 4.8, click: 'hit'},
    ],
    where: {search: async ({rect}) => { const r = await rect('#hsInput'); return [r[0] + 150, r[1] + r[3] / 2]; },
            hit: async ({page}) => page.evaluate(() => { const e = [...document.querySelectorAll('#hSpot [class*=row], #hSpot li')].find(e => e.offsetParent && /Mandibular Surgery/.test(e.textContent)); const r = e.getBoundingClientRect(); return [r.x + r.width * .4, r.y + r.height / 2]; })}},
  teach: {dur: 7.6, show: [0.1, 1.5],
    setup: openIAN,
    steps: [{glide: {t0: .2, t1: .9, from: [760, 600], to: 'play', arc: 16}}, {at: 1.0, click: 'play'}],
    where: {play: async ({rect}) => center(await rect('#btnPlay'))}},
  record: {dur: 11.0, show: [0.1, 9.6], lecture: true, rate: 2.2,   // the lecture runs ahead of the film so the transcript fills in
    setup: async ctx => { await openIAN(ctx); await ctx.ev('LEC.toasted.keys = 1; LEC.toasted.ctx = 1'); ctx.base = 0; await ctx.tick(0); },
    steps: [
      {glide: {t0: .15, t1: .8, from: [700, 420], to: 'rec', arc: 16}}, {at: .9, click: 'rec'},
      {glide: {t0: 1.35, t1: 1.8, to: 'title', arc: 8}}, {at: 1.85, call: async ({page}) => { await page.click('#lecStTitle', {clickCount: 3}); }},
      {at: 2.0, type: 'Nerves of the mandible', rate: .05, caret: '#lecStTitle'},
      {glide: {t0: 3.25, t1: 3.85, to: 'start', arc: 14}}, {at: 3.95, click: 'start', lecture0: true},
      {glide: {t0: 8.6, t1: 9.3, to: 'next', arc: 18}}, {at: 9.4, click: 'next'},
    ],
    where: {rec: async ({rect}) => center(await rect('#btnRec')), title: async ({rect}) => { const r = await rect('#lecStTitle'); return [r[0] + r[2] * .6, r[1] + r[3] / 2]; },
            start: async ({rect}) => center(await rect('#lecStartGo')), next: async ({rect}) => center(await rect('#btnNext'))}},
  review: {dur: 6.6, show: [1.2, 6.0], lecture: true,
    setup: async ctx => {
      const {page, ev, run} = ctx; await openIAN(ctx); await ctx.tick(0);
      await page.click('#btnRec'); await run(600); await page.fill('#lecStTitle', 'Nerves of the mandible'); await page.click('#lecStartGo'); await run(800);
      for (let k = 1; k <= 110; k++) { await ctx.tick(k); await run(120); if (k === 37 || k === 73) await ev('go(idx + 1)'); }   // the next topic, on its own slide; stopped before the script would repeat
      ctx.base = 110; await page.click('#recPanelStop'); await run(500);
      if (await page.locator('#recPanelConfirmYes').isVisible()) await page.click('#recPanelConfirmYes');
      await run(300);
      // The app's once-per-install toasts ("Ink, stickies… come to lecture slides later", "Rounds sees this slide's…")
      // would land on the slide's title the moment the lecture opens. Anyone past their first lecture has seen them.
      await ev('LEC.toasted.keys = 1; LEC.toasted.ctx = 1');
      const until = async q => { for (let k = 0; k < 120 && !await ev(q); k++) { await run(100); await ctx.wait(60); } };
      await until('LEC.review && !LEC.review.busy && LEC.review.props.length > 0');
      await ev("window._engineOk = true; window._engineInfo = {claude_key: {has: true}}; lecReviewHeadPaint(); lecReviewFootPaint(); document.getElementById('lecREngSw').click()");
      await until('!LEC.review.busy && LEC.review.props.length === 3');
      if (process.env.SLOG) console.log('answer:', (await ev("lecPost('/lecture/slides', {lid: LEC.review.lid, did: LEC.review.did || null, sections: [0, 1], engine: true, clear: .55}).then(r => JSON.stringify(r))")).slice(0, 1200));
      await ev("document.getElementById('lecREng').hidden = true");   // the slides are written; the switch's small print leaves the frame
      await run(8000);                                  // the "Recording saved" toast has gone
      await ev("window.toast = () => {}"); console.log('slides:', await ev("JSON.stringify([LEC.review.how, LEC.review.eng, LEC.review.notice, LEC.review.busy, LEC.review.props.map(p => [p.title, p.sec])])"));
    },
    steps: [{glide: {t0: 3.2, t1: 4.1, from: [760, 560], to: 'add', arc: 20}}, {at: 4.3, click: 'add'}],
    where: {add: async ({rect}) => center(await rect('#lecRAdd'))}},
};

(async () => {
  const S = SCENES[SCENE]; if (!S) throw new Error('no scene ' + SCENE);
  fs.rmSync(OUT, {recursive: true, force: true}); fs.mkdirSync(OUT, {recursive: true});
  const b = await boot({width: 1280, height: 800, dsf: DSF, fakeClock: true});
  const {page} = b;
  const ev = s => page.evaluate(s);
  const now = await page.evaluate(() => Date.now()); await page.clock.pauseAt(now + 2500);
  const run = ms => page.clock.runFor(ms);
  const rect = sel => page.evaluate(s => { const e = document.querySelector(s); if (!e) return null; const r = e.getBoundingClientRect(); return [r.x, r.y, r.width, r.height].map(v => +v.toFixed(1)); }, sel);
  try {
    let filmT = 0;   // the fake recorder's clock (film seconds); setup may run it ahead off camera
    const tick = async t => { filmT = t; await page.evaluate(t => fetch('/film/clock?t=' + t), t); };
    await ev(`try { PREF.set('narration','silent') } catch (e) {}`);
    await run(1500);
    const ctx = {page, ev, run, rect, tick, wait: b.wait, get filmT() { return filmT; }};
    let inkPts = null;
    ctx.inkPath = async () => { if (inkPts) return inkPts;
      const r = await rect('#zoomImg'); const k = r[2] / 940, X = v => r[0] + (110 + 96 + v * 3.55) * k, Y = p => r[1] + (10 + 452 - p * 2.42) * k;
      const c = [X(65), Y(137.5)], rx = 46 * k, ry = 38 * k; inkPts = [];
      for (let i = 0; i <= 44; i++) { const a = -2.2 + i / 44 * Math.PI * 2.15; inkPts.push([c[0] + Math.cos(a) * rx * (1 + .05 * Math.sin(i / 5)), c[1] + Math.sin(a) * ry]); }
      return inkPts; };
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
    // resolve the timeline
    const steps = S.steps.map(s => Object.assign({}, s));
    const typing = steps.filter(s => s.type).map(s => { const ts = []; let k = s.at; for (let i = 0; i < s.type.length; i++) { k += s.type[i] === ' ' ? s.rate * 1.5 : s.rate * (1 + .3 * ((i * 7) % 5) / 4); ts.push(k); } if (s.join) for (let i = s.join[0]; i < s.join[1]; i++) ts[i] = ts[s.join[1]]; return Object.assign(s, {ts, i: 0}); });
    const pos = {}; const where = async k => { if (typeof k !== 'string') return k; if (!pos[k]) pos[k] = await S.where[k](ctx); return pos[k]; };
    let cx = 640, cy = 400, ca = 0, lastMouse = [-1, -1], caret = null, drawing = null, pressUntil = -1;
    const fired = new Set();
    const total = Math.round(S.dur * FPS), t0 = Date.now(); let fakeMs = 0;
    const log = {scene: SCENE, dur: S.dur, events: []};
    for (let i = 0; i <= total; i++) {
      const t = i / FPS;
      const target = Math.round(i * 1000 / FPS); if (target > fakeMs) { await run(target - fakeMs); fakeMs = target; }
      if (S.lecture) await tick(ctx.base + t * (S.rate || 1));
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
        if (s.call) { fired.add(s); await s.call(ctx); log.events.push(['call', t]); }
        if (s.draw) { fired.add(s); const pts = await ctx.inkPath(); await page.mouse.move(pts[0][0], pts[0][1]); await page.mouse.down(); drawing = {at: s.at, until: s.until, pts}; log.events.push(['ink', t]); }
        if (s.reply) { const toks = s.reply.text.match(/\*\*[^*]+\*\*[.,:]?\s*|\[S\d\]\s*|\S+\s*/g);   // word groups, never splitting a **term** or a [S1]
          if (!s.began) { s.began = true; s.j = 0; await page.evaluate(title => { const i = SLIDES.findIndex(x => x.title === title), x = SLIDES[i];
            window.__emit = (e, v) => window.__filmReply.enqueue(new TextEncoder().encode('event: ' + e + '\ndata: ' + JSON.stringify(v) + '\n\n'));
            window.__emit('cites', [{n: 1, src: 'deck', i, key: x.key, title: x.title, unit: x.system, nums: []}]); window.__emit('ground', {outside: 0, weak: false}); }, s.reply.find); }
          const now = []; while (s.j < toks.length && t >= s.at + .1 + s.j * s.reply.gap) now.push(toks[s.j++]);
          if (now.length) await page.evaluate(l => l.forEach(c => window.__emit('delta', {t: c})), now);
          if (s.j >= toks.length && t >= s.at + .25 + toks.length * s.reply.gap) { fired.add(s); await page.evaluate(() => { window.__emit('done', {reason: 'ok', answered: true, cited: []}); window.__filmReply.close(); }); log.events.push(['replied', t]); } }
        if (s.type) { caret = s.caret; let typed = false; while (s.i < s.ts.length && t >= s.ts[s.i]) { await page.keyboard.insertText(s.type[s.i]); s.i++; typed = true; }
          await page.evaluate(v => { window.__typing = v; }, typed || (s.i > 0 && s.i < s.ts.length)); if (s.i >= s.ts.length) { fired.add(s); log.events.push(['typed', t]); await page.evaluate(() => { window.__typing = false; }); } } }
      await page.evaluate(a => { window.__paint(a); window.__sync(a.t * 1000); }, {cx, cy, ca, press: t < pressUntil, caret, t});
      if (i % EVERY === 0) fs.writeFileSync(OUT + '/' + String(i).padStart(5, '0') + '.jpg', await settled(page));
      if (i % 60 === 0) console.log(SCENE, 'frame', i, 'of', total, ((Date.now() - t0) / 1000).toFixed(0) + 's');
    }
    log.pos = pos; log.stage = await rect('#stage');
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
    if (process.env.SLOG) console.log(b.log());
  } finally { await Promise.race([b.close(), new Promise(r => setTimeout(r, 6000))]); }   // a browser that will not close does not hold the recording up
  process.exit(0);
})().catch(e => { console.error(String(e.stack || e).slice(0, 1800)); process.exit(1); });
