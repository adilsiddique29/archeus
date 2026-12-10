// Renders the app's own orb (initTutorOrb, lifted verbatim from the template) large, on a transparent ground.
const {chromium} = require(process.env.PLAYWRIGHT || 'playwright');
const fs = require('node:fs');
const tpl = fs.readFileSync(process.env.HOME + '/Library/Application Support/archeus Deck Tutor/deck/deck_tutor.template.html', 'utf8');
const a = tpl.indexOf('function initTutorOrb(){'), z = tpl.indexOf('/* ---------- annotations', a);
if (a < 0 || z < 0) throw new Error('orb source not found');
const src = tpl.slice(a, z);
const W = 1512, H = 624, FPS = 30;
(async () => {
  const browser = await chromium.launch({executablePath: '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', args: ['--hide-scrollbars', '--force-color-profile=srgb']});
  const page = await browser.newPage({viewport: {width: W, height: H}, deviceScaleFactor: 2});
  page.on('pageerror', e => console.log('pageerror', e.message)); page.on('console', m => console.log('console', m.text()));
  await page.clock.install({time: new Date('2026-12-10T09:41:00')});
  await page.setContent('<!doctype html><html><body style="margin:0;background:transparent;overflow:hidden"><div id="orb" style="width:' + W + 'px;height:' + H + 'px"><canvas id="orbCanvas" style="width:100%;height:100%;display:block"></canvas></div>'
    + '<script>let orbState="idle";let orbLevel=null;const orb={_lastVoice:0};function orbFallback(){console.log("nogl")}\n' + src + '\ninitTutorOrb();</script></body></html>');
  const now = await page.evaluate(() => Date.now()); await page.clock.pauseAt(now + 200);
  let ms = 0; const step = async n => { const target = Math.round(n * 1000 / FPS); await page.clock.runFor(target - ms); ms = target; };
  let n = 0;
  // settle
  for (; n < 75; n++) await step(n + 1);
  const seq = async (dir, frames, clip, at) => { fs.mkdirSync(dir, {recursive: true});
    for (let i = 0; i < frames; i++) { n++; await step(n); if (at) { const s = at(i / FPS); if (s) await page.evaluate(v => { orbState = v; }, s); }
      fs.writeFileSync(dir + '/' + String(i).padStart(4, '0') + '.png', await page.screenshot({type: 'png', omitBackground: true, clip})); } console.log(dir, frames); };
  await seq(__dirname + '/orb-idle', 150, {x: (W - 624) / 2, y: 0, width: 624, height: 624});
  await page.evaluate(() => { orbState = 'idle'; });
  await seq(__dirname + '/orb-end', 180, {x: 0, y: 0, width: W, height: H}, t => Math.abs(t - 0.9) < 1e-6 || (t > 0.9 && t < 0.94) ? 'speaking' : (t > 3.0 && t < 3.04 ? 'idle' : null));
  await browser.close();
})().catch(e => { console.error(String(e.stack || e).slice(0, 1500)); process.exit(1); });
