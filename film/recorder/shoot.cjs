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
const DSF = +arg('dsf', 3), EVERY = +arg('every', 1), OUT = arg('out', __dirname + '/frames'), END = +arg('end', 18), FPS = 30;
const clamp = (v, a = 0, b = 1) => Math.min(b, Math.max(a, v));
const mix = (a, b, t) => a + (b - a) * t;
const ease = t => { t = clamp(t); return t * t * t * (t * (6 * t - 15) + 10); };
const prog = (t, a, b) => clamp((t - a) / (b - a));

(async () => {
  fs.mkdirSync(OUT, {recursive: true});
  const b = await boot({width: 1280, height: 800, dsf: DSF, fakeClock: true});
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
    await b.wait(900);
    const center = r => [r[0] + r[2] / 2, r[1] + r[3] / 2];
    const rect = sel => page.evaluate(s => window.__rect(s), sel);
    const geo = {};
    geo.stage0 = await rect('#stage'); geo.orb0 = await rect('#orbTap');

    // ---- the performance, in film seconds ----
    const T = {click: 1.8, type0: 3.85, sendAt: 6.0, cites: 6.85, stream0: 6.95, streamGap: 0.086, srcClick: 12.6, noteClick: 14.7, noteType0: 15.2};
    const qTimes = []; { let k = T.type0; for (let i = 0; i < S.QUESTION.length; i++) { k += S.QUESTION[i] === ' ' ? .062 : .038 + (i % 7 === 3 ? .02 : 0) + (i % 5 === 1 ? .008 : 0); qTimes.push(k); } }
    const nTimes = []; { let k = T.noteType0; for (let i = 0; i < S.NOTE.length; i++) { k += S.NOTE[i] === ' ' ? .04 : .043 + (i % 4 === 2 ? .014 : 0); nTimes.push(k); } }
    const streamAt = S.CHUNKS.map((_, i) => T.stream0 + i * T.streamGap);
    const streamEnd = streamAt[streamAt.length - 1];
    console.log('typing ends', qTimes[qTimes.length - 1].toFixed(2), 'stream ends', streamEnd.toFixed(2), 'chunks', S.CHUNKS.length, 'note ends', nTimes[nTimes.length - 1].toFixed(2));
    let P = {orb: center(geo.orb0), send: null, src: null, note: [205, 505], inp: null};
    let st = {clicked: false, qi: 0, sent: false, cited: false, si: 0, done: false, srcDown: false, noteDown: false, ni: 0, focusQ: false};
    let cx = 700, cy = 470, ca = 0, lastMouse = [-1, -1];

    const now = await page.evaluate(() => Date.now());
    await page.clock.pauseAt(now + 2500);
    let fakeMs = 0;
    const total = Math.round(END * FPS);
    const t0 = Date.now();
    for (let i = 0; i <= total; i++) {
      const t = i / FPS;
      const target = Math.round(i * 1000 / FPS); if (target > fakeMs) { await page.clock.runFor(target - fakeMs); fakeMs = target; }
      // cursor path
      let press = false, caret = null;
      if (t < T.click + .5) { const k = ease(prog(t, .35, T.click - .22)); cx = mix(742, P.orb[0], k); cy = mix(468, P.orb[1], k) - Math.sin(k * Math.PI) * 26;
        ca = clamp(prog(t, .3, .55)) * (1 - prog(t, T.click + .28, T.click + .5)); press = t >= T.click - .03 && t < T.click + .1; }
      else if (P.send && t >= T.sendAt - .62 && t < T.sendAt + .5) { const k = ease(prog(t, T.sendAt - .6, T.sendAt - .1)); cx = mix(P.send[0] - 150, P.send[0], k); cy = mix(P.send[1] - 46, P.send[1], k);
        ca = prog(t, T.sendAt - .6, T.sendAt - .42) * (1 - prog(t, T.sendAt + .25, T.sendAt + .48)); press = t >= T.sendAt - .03 && t < T.sendAt + .1; }
      else if (P.src && t >= T.srcClick - 1.15 && t < T.noteClick + .45) {
        if (t < T.srcClick + .35) { const k = ease(prog(t, T.srcClick - 1.1, T.srcClick - .18)); cx = mix(P.src[0] + 70, P.src[0], k); cy = mix(P.src[1] - 150, P.src[1], k); press = t >= T.srcClick - .03 && t < T.srcClick + .1; }
        else { const k = ease(prog(t, T.srcClick + .45, T.noteClick - .25)); cx = mix(P.src[0], P.note[0], k); cy = mix(P.src[1], P.note[1], k) - Math.sin(k * Math.PI) * 34; press = t >= T.noteClick - .03 && t < T.noteClick + .16; }
        ca = prog(t, T.srcClick - 1.1, T.srcClick - .9) * (1 - prog(t, T.noteClick + .2, T.noteClick + .42)); }
      else ca = 0;
      if (ca > 0 && (Math.abs(cx - lastMouse[0]) > .2 || Math.abs(cy - lastMouse[1]) > .2)) { await page.mouse.move(cx, cy); lastMouse = [cx, cy]; }
      // actions
      if (t >= T.click && !st.clicked) { st.clicked = true; await page.mouse.click(P.orb[0], P.orb[1]); }
      if (st.clicked && !st.focusQ && t >= T.click + .9) { st.focusQ = true; await page.evaluate(() => document.getElementById('cslIn').focus());
        geo.panel = await rect('#cslPanel'); geo.input = await rect('#cslIn'); geo.sendBtn = await rect('#cslSend'); geo.stage1 = await rect('#stage'); geo.head = await rect('#cslHead'); geo.orb1 = await rect('#orbTap'); geo.foot = await rect('#cslFoot');
        P.send = center(geo.sendBtn); }
      if (st.focusQ && !st.sent) { caret = t >= T.type0 - .9 ? 'ask' : null;
        let typed = false; while (st.qi < qTimes.length && t >= qTimes[st.qi]) { await page.keyboard.insertText(S.QUESTION[st.qi]); st.qi++; typed = true; }
        await page.evaluate(v => { window.__typing = v; }, typed || (st.qi > 0 && st.qi < qTimes.length)); }
      if (t >= T.sendAt && !st.sent) { st.sent = true; caret = null; await page.mouse.click(P.send[0], P.send[1]); }
      if (st.sent && !st.cited && t >= T.cites) { st.cited = true; await page.evaluate(src => { window.__emit('cites', [src]); window.__emit('ground', {outside: 0, weak: false}); }, S.SOURCE); }
      if (st.cited && !st.done) { let batch = ''; const list = []; while (st.si < S.CHUNKS.length && t >= streamAt[st.si]) { list.push(S.CHUNKS[st.si]); st.si++; }
        if (list.length) await page.evaluate(l => l.forEach(c => window.__emit('delta', {t: c})), list);
        if (st.si === S.CHUNKS.length && t >= streamEnd + .12) { st.done = true; await page.evaluate(() => { window.__emit('done', {reason: 'ok', answered: true, cited: []}); window.__filmReply.close(); }); } }
      if (st.done && !P.src && t >= streamEnd + .9) { geo.srcRow = await rect('.csl-srcgo'); geo.body = await rect('#cslBody'); geo.answer = await rect('#cslBody .csl-a'); geo.question = await rect('#cslBody .csl-q');
        geo.kts = await page.evaluate(() => [...document.querySelectorAll('#cslBody .csl-kt')].slice(0, 6).map(e => window.__rect(e)));
        if (geo.srcRow) P.src = [geo.srcRow[0] + 150, geo.srcRow[1] + geo.srcRow[3] / 2]; }
      if (P.src && t >= T.srcClick && !st.srcDown) { st.srcDown = true; await page.mouse.click(P.src[0], P.src[1]); }
      if (st.srcDown && !geo.stage2 && t >= T.srcClick + 1.2) { geo.stage2 = await rect('#stage'); geo.idx = await page.evaluate(() => idx); }
      if (st.srcDown && t >= T.noteClick && !st.noteDown) { st.noteDown = true; await page.mouse.dblclick(P.note[0], P.note[1]); }
      if (st.noteDown) { caret = t >= T.noteClick + .2 ? 'note' : null; let typed = false;
        while (st.ni < nTimes.length && t >= nTimes[st.ni]) { await page.keyboard.insertText(S.NOTE[st.ni]); st.ni++; typed = true; }
        await page.evaluate(v => { window.__typing = v; }, typed || (st.ni > 0 && st.ni < nTimes.length));
        if (!geo.note && t >= T.noteClick + .8) { geo.note = await rect('.stky'); geo.noteFocus = await page.evaluate(() => document.activeElement.className + '|' + document.activeElement.isContentEditable + '|' + document.hasFocus()); } }
      await page.evaluate(a => { window.__paint(a); window.__sync(a.t * 1000); }, {cx, cy, ca, press, caret, t});
      if (i % EVERY === 0) fs.writeFileSync(OUT + '/' + String(i).padStart(5, '0') + '.jpg', await settled(page));
      if (i % 60 === 0) console.log('frame', i, 'of', total, ((Date.now() - t0) / 1000).toFixed(0) + 's');
    }
    geo.T = T; geo.qEnd = qTimes[qTimes.length - 1]; geo.streamEnd = streamEnd; geo.noteEnd = nTimes[nTimes.length - 1];
    geo.final = await page.evaluate(() => ({idx, orbState, text: cslBody.innerText.slice(0, 200), stk: [...document.querySelectorAll('.stkytxt')].map(e => e.textContent), nums: document.querySelectorAll('.csl-num').length}));
    fs.writeFileSync(OUT + '/geo.json', JSON.stringify(geo, null, 1));
    console.log(JSON.stringify(geo));
  } finally { await Promise.race([b.close(), new Promise(r => setTimeout(r, 6000))]); }   // a browser that will not close does not hold the recording up
  process.exit(0);
})().catch(e => { console.error(String(e.stack || e).slice(0, 1800)); process.exit(1); });
