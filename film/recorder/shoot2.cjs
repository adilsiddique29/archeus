// The orb's features for the Ask archeus film: the model menu, Beyond, Vignette me and Add to folder.
// Runs the app's own offline demo engine (ARCHEUS_CANNED) with throwaway test keys; answers are scripted, nothing leaves the Mac.
// Also needs deck/consult.py copied beside the throwaway deck (app/consult.py).
// Records the real app on an exact 30 fps clock: timers and requestAnimationFrame run on a stepped clock,
// and every CSS animation and transition is held to the same film time, so nothing depends on capture speed.
const {boot} = require('./boot.cjs');
// A frame, drawn twice when the page is changing a lot: under load Chrome can leave a tile black in the first (see holes.py)
let lastSize = 0;
const settled = async page => { const shot = () => page.screenshot({type: 'jpeg', quality: 95}); let a = await shot();
  if (Math.abs(a.length - lastSize) > lastSize * .01) { for (let k = 0; k < 6; k++) { await new Promise(r => setTimeout(r, 120)); const b = await shot(), same = b.equals(a); a = b; if (same) break; } }
  lastSize = a.length; return a; };
const S = require('./script.cjs');
const fs = require('node:fs');
const arg = (n, d) => { const i = process.argv.indexOf('--' + n); return i < 0 ? d : process.argv[i + 1]; };
const DSF = +arg('dsf', 3), EVERY = +arg('every', 1), OUT = arg('out', __dirname + '/frames2'), END = +arg('end', 32.4), FPS = 30;
const clamp = (v, a = 0, b = 1) => Math.min(b, Math.max(a, v));
const mix = (a, b, t) => a + (b - a) * t;
const ease = t => { t = clamp(t); return t * t * t * (t * (6 * t - 15) + 10); };
const prog = (t, a, b) => clamp((t - a) / (b - a));

(async () => {
  fs.mkdirSync(OUT, {recursive: true});
  const b = await boot({width: 1280, height: 800, dsf: DSF, fakeClock: true, canned: true});
  const {page} = b;
  try {
    await page.evaluate(seeds => {
      APP_CHAT.seeds.splice(0, APP_CHAT.seeds.length, ...seeds);
      const st = document.createElement('style');
      st.textContent = 'html,body,body *{cursor:none!important}#cslIn,.stkytxt{caret-color:transparent!important}'
        + '#film-cursor{position:fixed;left:0;top:0;z-index:2147483646;pointer-events:none;width:21px;height:30px;opacity:0;transform-origin:3px 2px;filter:drop-shadow(0 1.5px 2.5px rgba(0,0,0,.55))}'
        + '#film-caret{position:fixed;left:0;top:0;z-index:2147483645;pointer-events:none;width:1.5px;border-radius:1px;background:#8fdcff;display:none}';
      document.head.append(st);
      const cur = document.createElement('div'); cur.id = 'film-cursor';
      cur.innerHTML = '<svg xmlns="http://www.w3.org/2000/svg" width="21" height="30" viewBox="0 0 21 30"><path d="M3 2v21.2l5.1-4.9 4.1 8.6 3.6-1.7-4.1-8.4h7.1z" fill="#0b0d12" stroke="#fff" stroke-width="1.5" stroke-linejoin="round"/></svg>';
      const car = document.createElement('div'); car.id = 'film-caret'; document.body.append(cur, car);
      const seen = new WeakMap(), done = new WeakSet(); let first = true;
      // hold every animation and transition to film time (ms)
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
        let box = null;
        if (caret === 'ask') { const el = document.getElementById('cslIn'), r = el.getBoundingClientRect(), cs = getComputedStyle(el);
          meas.font = cs.fontWeight + ' ' + cs.fontSize + ' ' + cs.fontFamily;
          const lh = parseFloat(cs.fontSize) * 1.25;
          box = [r.x + parseFloat(cs.paddingLeft) + meas.measureText(el.value).width + 1, r.y + parseFloat(cs.paddingTop) + (parseFloat(cs.lineHeight) - lh) / 2, lh]; }
        if (caret === 'note') { const sel = getSelection(); if (sel.rangeCount) { const rr = sel.getRangeAt(0).getClientRects(); const r = rr[rr.length - 1] || sel.getRangeAt(0).getBoundingClientRect();
          if (r && r.height) box = [r.right + .5, r.y, r.height]; else { const e = document.activeElement.getBoundingClientRect(), cs = getComputedStyle(document.activeElement); box = [e.x + parseFloat(cs.paddingLeft || 0), e.y + parseFloat(cs.paddingTop || 0), parseFloat(cs.fontSize) * 1.25]; } } }
        const on = box && (caret === 'ask' || caret === 'note') && (window.__typing || Math.floor(t * 1.9) % 2 === 0);
        car.style.display = on ? 'block' : 'none';
        if (box) { car.style.transform = 'translate(' + box[0].toFixed(2) + 'px,' + box[1].toFixed(2) + 'px)'; car.style.height = box[2].toFixed(2) + 'px';
          car.style.background = caret === 'note' ? '#3b3520' : '#8fdcff'; }
      };
      window.__rect = sel => { const e = typeof sel === 'string' ? document.querySelector(sel) : sel; if (!e) return null; const r = e.getBoundingClientRect(); return [r.x, r.y, r.width, r.height].map(v => +v.toFixed(1)); };
      window.__emit = (e, v) => window.__filmReply.enqueue(new TextEncoder().encode('event: ' + e + '\ndata: ' + JSON.stringify(v) + '\n\n'));
    }, S.SEEDS);
    await b.wait(600);
    const wait = b.wait;
    await page.evaluate(() => { fdCreate('Cardio boards'); fdCreate('Exam week'); document.querySelectorAll('textarea,input,[contenteditable]').forEach(e => e.spellcheck = false); document.body.spellcheck = false; });
    await page.evaluate(() => go(1)); await wait(1500);
    await page.evaluate(() => document.getElementById('orbTap').click()); await wait(1600);
    await page.evaluate(() => { window.__mark = (scope, text, last) => { const L = [...document.querySelectorAll(scope)].filter(e => e.offsetParent && e.innerText && e.innerText.replace(/\s+/g, ' ').trim().includes(text));
      const e = last ? L[L.length - 1] : L[0]; if (window.__dbg) console.log(L.length); document.querySelectorAll('[data-film]').forEach(x => x.removeAttribute('data-film')); if (e) e.setAttribute('data-film', '1'); return !!e; }; });
    const rect = sel => page.evaluate(s => window.__rect(s), sel);
    const center = r => [r[0] + r[2] / 2, r[1] + r[3] / 2];
    const P2 = {n: 1, src: 'deck', i: 1, key: 'tour-cv-2', title: 'Afterload and ventricular emptying', unit: 'Cardiovascular physiology', nums: ['120', '50', '65']};
    const W1 = {n: 2, src: 'web', i: 0, key: 'web:0', title: 'Afterload - Wikipedia', unit: 'Web', topic: 'en.wikipedia.org', url: 'https://en.wikipedia.org/wiki/Afterload'};
    const W2 = {n: 3, src: 'web', i: 1, key: 'web:1', title: 'Cardiac output - Wikipedia', unit: 'Web', topic: 'en.wikipedia.org', url: 'https://en.wikipedia.org/wiki/Cardiac_output'};
    const words = s => { const t = s.match(/\*\*[^*]+\*\*[.,:]?\s*|\[S\d\]\s*|\S+\s*/g); const o = []; let c = ''; for (const k of t) { c += k; if (c.length >= 11 || /\n/.test(k)) { o.push(c); c = ''; } } if (c) o.push(c); return o; };
    // Beyond: the slide's half of the answer, then what the two web pages add (each point is one those pages make).
    const A1 = '**Yes, it falls.**\nOn your slide, a higher **afterload** means the ventricle empties less, so **stroke volume** drops. [S1]\n\n**Beyond your slides**\n'
      + '- **The math:** cardiac output is heart rate × stroke volume, so a smaller stroke volume means less output unless the heart rate rises. [S3]\n'
      + '- **The direction:** as afterload increases, **cardiac output decreases**. [S2]\n'
      + '- **Over time:** a weak ventricle dilates, its wall stress rises, and the higher afterload limits output further. [S2]\n'
      + '- **In the clinic:** this is the basis for **afterload reduction** as a treatment strategy in heart failure. [S2]\n\n'
      + '**For the exam:** afterload ↑, ESV ↑, SV ↓. [S1]';
    const VG = ['STEM: A man with long-standing hypertension has an echocardiogram. His left ventricle holds 120 mL at the end of diastole and 65 mL at the end of systole. [S1]\n', 'QUESTION: What is his stroke volume?\n', 'A. 65 mL\nB. 55 mL\nC. 120 mL\n', 'D. 185 mL\nE. 46 mL\n---\n',
      'ANSWER: B — 55 mL [S1]\nWHY: Stroke volume is EDV − ESV: 120 − 65 = 55 mL. [S1]\n', 'WHY NOT: A — 65 mL is the end-systolic volume, the blood left behind. [S1]'];
    const A2 = '**Less emptying.** Higher aortic pressure opposes ejection, so with preload and contractility unchanged, **ESV rises** and **stroke volume falls**. [S1]';
    const Q1 = 'Does afterload change cardiac output?', Q2 = 'Why does stroke volume fall when afterload rises?';
    // the performance, in recording seconds: clicks (with what to aim at) and what the engine sends
    const clicks = [
      {t: 1.2, aim: () => '#cslModel'},
      {t: 3.0, aim: async () => (await page.evaluate(() => window.__mark('#cslMenuList button, #cslMenuList [role=option], #cslMenuList li', 'Claude Opus 5.5'))) && '[data-film]'},
      {t: 4.6, aim: () => '#cslWeb'},
      {t: 7.1, aim: () => '#cslSend'},
      {t: 15.1, aim: () => '#cslWeb'},
      {t: 16.2, aim: async () => (await page.evaluate(() => window.__mark('#cslPanel button', 'Vignette me', true))) && '[data-film]'},
      {t: 18.0, aim: async () => (await page.evaluate(() => window.__mark('#cslBody button', 'Show options', true))) && '[data-film]'},
      {t: 19.4, aim: async () => (await page.evaluate(() => window.__mark('#cslBody .csl-vig button', 'B 55 mL', true))) && '[data-film]'},
      {t: 22.1, aim: async () => (await page.evaluate(() => window.__mark('#cslBody button', 'Got it', true))) && '[data-film]'},
      {t: 23.3, aim: () => '#cslIn', focus: true},
      {t: 26.0, aim: () => '#cslSend'},
      {t: 28.7, aim: async () => (await page.evaluate(() => window.__mark('#cslBody button[data-act=ffolder]', 'Add to folder', true))) && '[data-film]'},
      {t: 30.0, aim: async () => (await page.evaluate(() => window.__mark('#fdPop button, #fdPop [role=option], #fdPop li', 'Cardio boards'))) && '[data-film]'},
    ];
    const typing = [];
    { let k = 5.05; for (const ch of Q1) { k += ch === ' ' ? .058 : .036 + (typing.length % 7 === 3 ? .018 : 0); typing.push([k, ch]); } }
    { let k = 23.65; for (const ch of Q2) { k += ch === ' ' ? .05 : .032 + (typing.length % 6 === 2 ? .016 : 0); typing.push([k, ch]); } }
    const emits = [];
    emits.push([7.6, 'cites', [P2, W1, W2]], [7.6, 'widened', 'web'], [7.6, 'ground', {outside: 2, weak: false}]);
    words(A1).forEach((c, i) => emits.push([7.7 + i * .05, 'delta', {t: c}]));
    emits.push([7.7 + words(A1).length * .05 + .1, 'done', null]);
    emits.push([16.7, 'cites', [P2]], [16.7, 'ground', {outside: 0, weak: false}]);
    emits.push([17.1, 'delta', {t: VG.join('')}], [17.1, 'done', null]);
    emits.push([26.5, 'cites', [P2]], [26.5, 'ground', {outside: 0, weak: false}]);
    words(A2).forEach((c, i) => emits.push([26.6 + i * .075, 'delta', {t: c}]));
    emits.push([26.6 + words(A2).length * .075 + .1, 'done', null]);
    const geo = {clicks: []};
    let cx = 1040, cy = 560, ca = 0, last = [-1, -1], ci = 0, ti = 0, ei = 0, from = null, target = null, down = -1;
    const now = await page.evaluate(() => Date.now());
    await page.clock.pauseAt(now + 2500);
    let fakeMs = 0; const total = Math.round(END * FPS); const t0 = Date.now();
    for (let i = 0; i <= total; i++) {
      const t = i / FPS;
      const ms = Math.round(i * 1000 / FPS); if (ms > fakeMs) { await page.clock.runFor(ms - fakeMs); fakeMs = ms; }
      // aim the next click 0.7 s ahead
      const c = clicks[ci];
      if (c && !target && t >= c.t - .7) { const sel = await c.aim(); const r = sel && await rect(sel); target = r ? center(r) : [cx, cy]; from = [cx, cy]; geo.clicks.push({t: c.t, r}); }
      let press = false;
      if (c && target) {
        const k = ease(prog(t, c.t - .68, c.t - .1));
        cx = mix(from[0], target[0], k); cy = mix(from[1], target[1], k) - Math.sin(k * Math.PI) * 22;
        ca = Math.max(ca, prog(t, c.t - .7, c.t - .5));
        press = t >= c.t - .03 && t < c.t + .1;
        if (t >= c.t) { await page.mouse.move(target[0], target[1]); await page.mouse.click(target[0], target[1]); if (c.focus) await page.evaluate(() => document.getElementById('cslIn').focus()); ci++; target = null; down = t; }
      }
      const nextC = clicks[ci];
      const idle = !target && (!nextC || nextC.t - t > 1.0) && down >= 0 && t - down > .5;
      if (idle) ca = Math.max(0, ca - 1 / (FPS * .25));
      if (ca > 0 && (Math.abs(cx - last[0]) > .2 || Math.abs(cy - last[1]) > .2)) { await page.mouse.move(cx, cy); last = [cx, cy]; }
      // once the Beyond answer is in, the panel glides down to its last lines and the sources, web ones labeled (rec 10.9 → 12.3)
      if (t >= 10.9 && t <= 12.4) await page.evaluate(k => { const b = document.getElementById('cslBody'); if (window.__b0 === undefined) window.__b0 = b.scrollTop;
        b.scrollTop = window.__b0 + (b.scrollHeight - b.clientHeight - window.__b0) * k; }, ease(prog(t, 10.9, 12.3)));
      // the options are shown: the panel glides down until the question and all five are in view (rec 18.1 → 18.65)
      if (t >= 18.1 && t <= 18.75) await page.evaluate(k => { const b = document.getElementById('cslBody'); if (window.__o0 === undefined) { window.__o0 = b.scrollTop; const q = [...b.querySelectorAll('.csl-q')].pop(); window.__o1 = q.getBoundingClientRect().top - b.getBoundingClientRect().top - 14; }
        b.scrollTop = window.__o0 + window.__o1 * k; }, ease(prog(t, 18.1, 18.65)));
      // after the pick, the panel glides down to the grade row (rec 20.4 → 21.4)
      if (t >= 20.4 && t <= 21.5) await page.evaluate(k => { const b = document.getElementById('cslBody'); if (window.__s0 === undefined) window.__s0 = b.scrollTop;
        b.scrollTop = window.__s0 + (b.scrollHeight - b.clientHeight - window.__s0) * k; }, ease(prog(t, 20.4, 21.4)));
      let typed = false; while (ti < typing.length && t >= typing[ti][0]) { await page.keyboard.insertText(typing[ti][1]); ti++; typed = true; }
      const typingNow = typing.some(([k]) => k > t - .25 && k < t + .25);
      const caret = (t > 4.9 && t < 7.1) || (t > 23.35 && t < 26.0) ? 'ask' : null;
      await page.evaluate(v => { window.__typing = v; }, typed || typingNow);
      while (ei < emits.length && t >= emits[ei][0]) { const [, e, v] = emits[ei++];
        if (e === 'done') await page.evaluate(() => { window.__emit('done', {reason: 'ok', answered: true, cited: []}); window.__filmReply.close(); });
        else await page.evaluate(([e, v]) => window.__emit(e, v), [e, v]); }
      if (Math.abs(t - 3.9) < .02) geo.menuGone = await rect('#cslPanel');
      if (Math.abs(t - 2.4) < .02) geo.menu = await rect('#cslMenuList');
      if (Math.abs(t - 14.5) < .02) { geo.ans1 = await rect('#cslBody .csl-a:last-of-type'); geo.body = await rect('#cslBody'); }
      if (Math.abs(t - 18.3) < .02) geo.vig = await rect('#cslBody .csl-vig:last-of-type');
      if (Math.abs(t - 29.8) < .02) geo.pop = await rect('#fdPop');
      if (Math.abs(t - 31.3) < .02) geo.text = await page.evaluate(() => cslBody.innerText.slice(-400));
      await page.evaluate(a => { window.__paint(a); window.__sync(a.t * 1000); }, {cx, cy, ca, press, caret, t});
      if (i % EVERY === 0) fs.writeFileSync(OUT + '/' + String(i).padStart(5, '0') + '.jpg', await settled(page));
      if (i % 60 === 0) console.log('frame', i, 'of', total, ((Date.now() - t0) / 1000).toFixed(0) + 's');
    }
    geo.panel = await rect('#cslPanel');
    fs.writeFileSync(OUT + '/geo.json', JSON.stringify(geo, null, 1)); console.log(JSON.stringify(geo));
  } finally { await Promise.race([b.close(), new Promise(r => setTimeout(r, 6000))]); }   // a browser that will not close does not hold the recording up
  process.exit(0);
})().catch(e => { console.error(String(e.stack || e).slice(0, 1800)); process.exit(1); });
