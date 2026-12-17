// Records the Residency app's own page live, on a stepped 30 fps clock (as ../tour/shoot.cjs does), with the film's made-up
// state: `phone` scenes see-through at the size the open iPhone Duo gives the page (587x669 beside the app's native
// sidebar, 867x669 with it closed) at 3x, so plate.swift lays them 1:1 on the Simulator's own screen; `mac` scenes as the
// Mac app's page, 1280x800 at 3x. No network, no model: every answer is the app's own.
// Usage: node live.cjs <scene> <index.html> <state.json> <out dir> [every nth frame]
const {chromium} = require(process.env.PLAYWRIGHT || '/Applications/ChatGPT.app/Contents/Resources/cua_node/lib/node_modules/playwright');
const {pathToFileURL} = require('node:url'); const fs = require('node:fs');
const [, , SCENE, INDEX, STATE, OUT, EVERY = 1] = process.argv;
const clamp = (v, a = 0, b = 1) => Math.min(b, Math.max(a, v)), mix = (a, b, t) => a + (b - a) * t;
const ease = t => { t = clamp(t); return t * t * t * (t * (6 * t - 15) + 10); };
const wait = ms => new Promise(r => setTimeout(r, ms));
const TODO = {t: 'Email the Michigan coordinator', due: '2026-12-21'};
const SCENES = {
  map: {w: 867, hash: 'map', dur: 5, steps: [{at: 2.0, tap: 'label:has(#map-mine)'}]},
  program: {w: 587, hash: 'overview', dur: 5.5, before: `__residency.openProgram('p072','chart')`, steps: [{at: 2.0, tap: 'text=Scorecard'}]},
  compare: {w: 587, hash: 'compare', dur: 4, steps: []},
  deadlines: {w: 587, hash: 'deadlines', dur: 5, steps: [{at: 1.2, until: 2.6, scrollTo: 'text=Up next', top: 60}]},
  externships: {w: 587, hash: 'externships', dur: 4.5, steps: []},
  rank: {w: 587, hash: 'rank', dur: 5, steps: [{at: 1.6, tap: '[data-act="rankfit"]'}]},
  assist: {w: 587, hash: 'overview', dur: 7, steps: [{at: 3.0, run: `__residency.applyOps(JSON.stringify([{id:'film-1',ops:[{program:'p089',todos:${JSON.stringify(TODO)}}]}]))`}]},
  macask: {mac: true, hash: 'overview', dur: 8, steps: [
    {glide: [.3, 1.1], to: '#btnAsk', from: [640, 470]}, {at: 1.2, click: '#btnAsk'},
    {at: 1.9, type: 'When is my next deadline?', rate: .055, sel: '#askIn'}, {at: 4.0, key: 'Enter'}]},
};
(async () => {
  const S = SCENES[SCENE], W = S.mac ? 1280 : S.w, H = S.mac ? 800 : 669;
  fs.mkdirSync(OUT, {recursive: true});
  const b = await chromium.launch({executablePath: '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', args: ['--hide-scrollbars', '--force-color-profile=srgb']});
  const p = await b.newPage({viewport: {width: W, height: H}, deviceScaleFactor: 3, isMobile: !S.mac, hasTouch: !S.mac, colorScheme: 'dark'});
  p.on('pageerror', e => console.log('pageerror:', String(e.message).slice(0, 200)));
  await p.route(/^https?:/, r => r.abort());
  await p.clock.install({time: new Date(process.env.FILM_NOW || '2026-12-16T19:41:00')});
  await p.addInitScript(([mac, st]) => {
    if (!mac) window.__ARW_HOST = {platform: 'iphone', posture: 'open', nativeDoor: true, nativeNav: true, noun: 'iPhone', ts: 1};
    window.webkit = {messageHandlers: {omfs: {postMessage() {}}}};
    window.__OMFS_NATIVE_STATE = Object.assign({version: 1}, st);
  }, [!!S.mac, JSON.parse(fs.readFileSync(STATE, 'utf8'))]);
  await p.goto(pathToFileURL(INDEX).href + '#' + S.hash);
  let fake = 0; const run = async ms => { for (let k = 0; k < ms; k += 100) { await p.clock.runFor(100); await wait(15); } };
  await run(3000); await p.evaluate(() => document.fonts.ready);
  if (S.mac) { await p.evaluate(() => document.getElementById('scGo').click()); await run(3000); }
  if (S.before) { console.log('before', await p.evaluate(S.before)); await run(2500); }
  await p.evaluate(mac => {
    const st = document.createElement('style');
    st.textContent = (mac ? 'html,body,body *{cursor:none!important}' : '') + '*{caret-color:transparent!important;scroll-behavior:auto!important}'
      + '#fp{position:fixed;left:0;top:0;z-index:2147483646;pointer-events:none;opacity:0}'
      + (mac ? '#fp{width:21px;height:30px;transform-origin:3px 2px;filter:drop-shadow(0 1.5px 2.5px rgba(0,0,0,.55))}'
             : '#fp{width:44px;height:44px;margin:-22px 0 0 -22px;border-radius:50%;background:rgba(255,255,255,.34);box-shadow:0 0 0 1.5px rgba(255,255,255,.55)}');
    document.head.append(st); const c = document.createElement('div'); c.id = 'fp';
    if (mac) c.innerHTML = '<svg xmlns="http://www.w3.org/2000/svg" width="21" height="30" viewBox="0 0 21 30"><path d="M3 2v21.2l5.1-4.9 4.1 8.6 3.6-1.7-4.1-8.4h7.1z" fill="#0b0d12" stroke="#fff" stroke-width="1.5" stroke-linejoin="round"/></svg>';
    document.body.append(c);
    const seen = new WeakMap(), done = new WeakSet(); let first = true;
    window.__sync = t => { for (const a of document.getAnimations()) { if (done.has(a)) continue; let o = seen.get(a);
      if (o === undefined) { o = first && typeof a.currentTime === 'number' ? a.currentTime - t : -t; seen.set(a, o); }
      try { a.pause(); const end = a.effect ? a.effect.getComputedTiming().endTime : Infinity; if (isFinite(end) && o + t >= end) { done.add(a); a.finish(); } else a.currentTime = o + t; } catch (e) {} } first = false; };
  }, !!S.mac);
  const mid = async sel => { const r = await p.locator(sel).first().boundingBox(); return [r.x + r.width / 2, r.y + r.height / 2]; };
  let cx = 0, cy = 0, tapAt = -9, a = null, b2 = null; const steps = S.steps.map(s => ({...s}));
  for (let i = 0; i <= Math.round(S.dur * 30); i++) {
    const t = i / 30, target = Math.round(i * 1000 / 30); if (target > fake) { await p.clock.runFor(target - fake); fake = target; }
    let op = 0, sc = 1;
    for (const s of steps) {
      if (s.glide) { if (t >= s.glide[0]) { if (!s.b) s.b = await mid(s.to); const k = ease((t - s.glide[0]) / (s.glide[1] - s.glide[0])); if (k <= 1 && t < s.glide[1] + .1) { cx = mix(s.from[0], s.b[0], k); cy = mix(s.from[1], s.b[1], k) - Math.sin(k * Math.PI) * 18; await p.mouse.move(cx, cy); } }
        op = Math.max(op, clamp((t - s.glide[0]) / .2) * (1 - clamp((t - s.glide[1] - .5) / .3))); continue; }
      if (s.tap && t >= s.at - .25 && !s.pos) s.pos = await mid(s.tap);
      if (s.tap && s.pos && t < s.at + .4) { [cx, cy] = s.pos; tapAt = s.at; }
      if (s.scrollTo && t >= s.at) { if (s.y0 === undefined) { const r = await p.locator(s.scrollTo).first().boundingBox(); s.y0 = await p.evaluate(() => scrollY); s.y1 = s.y0 + r.y - s.top; }
        if (!s.end) { const k = ease((t - s.at) / (s.until - s.at)); await p.evaluate(y => scrollTo(0, y), mix(s.y0, s.y1, k)); if (k >= 1) s.end = true; } continue; }
      if (s.type && t >= s.at) { s.i = s.i || 0; while (s.i < s.type.length && t >= s.at + s.i * s.rate * (1 + .25 * ((s.i * 7) % 5) / 4)) await p.keyboard.insertText(s.type[s.i++]); continue; }
      if (s.done || s.at === undefined || t < s.at - .001) continue;
      s.done = true;
      if (s.tap) await p.touchscreen.tap(...s.pos);
      if (s.click) { const m = await mid(s.click); await p.mouse.click(...m); }
      if (s.key) await p.keyboard.press(s.key);
      if (s.run) console.log(await p.evaluate(s.run));
    }
    if (!S.mac) { const u = t - tapAt; op = clamp((u + .22) / .18) * (1 - clamp((u - .08) / .22)); sc = mix(1.25, .9, ease((u + .22) / .22)); }
    await p.evaluate(([x, y, op, sc, mac, t]) => { const c = document.getElementById('fp'); c.style.opacity = op; c.style.transform = `translate(${mac ? x - 3 : x}px,${mac ? y - 2 : y}px) scale(${sc})`; __sync(t * 1000); }, [cx, cy, op, sc, !!S.mac, t]);
    if (i % +EVERY === 0) { const f = OUT + '/' + String(i).padStart(5, '0'); await p.screenshot(S.mac ? {path: f + '.jpg', type: 'jpeg', quality: 95} : {path: f + '.png', omitBackground: true}); }
  }
  console.log(SCENE, 'ok'); await b.close();
})().catch(e => { console.error(String(e.stack).slice(0, 900)); process.exit(1); });
