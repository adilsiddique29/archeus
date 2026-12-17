// The Residency Mac app's own page (read from the installed app, never written), at the MacBook's 1280x800 at 3x,
// with the film's made-up state (drone/state.json), as the Mac app hands it over: the door, then, past Scrub in,
// the page. Its clock is the film's (Wednesday evening, December 16) so the door's day lines are the film's.
// Usage: node mac.cjs <index.html> <state.json> <out dir> [hash]
//   writes <out>/door.png and <out>/page.png
const {chromium} = require(process.env.PLAYWRIGHT || '/Applications/ChatGPT.app/Contents/Resources/cua_node/lib/node_modules/playwright');
const {pathToFileURL} = require('node:url'); const fs = require('node:fs'); const path = require('node:path');
const [, , INDEX, STATE, OUT, HASH = 'overview'] = process.argv;
const state = JSON.parse(fs.readFileSync(STATE, 'utf8'));
(async () => {
  fs.mkdirSync(OUT, {recursive: true});
  const b = await chromium.launch({executablePath: '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',
    args: ['--hide-scrollbars', '--force-color-profile=srgb']});
  const p = await b.newPage({viewport: {width: 1280, height: 800}, deviceScaleFactor: 3, colorScheme: 'dark', reducedMotion: 'no-preference'});
  p.on('pageerror', e => console.log('pageerror:', String(e.message).slice(0, 200)));
  await p.route(/^https?:/, r => r.abort());                  // nothing leaves this machine
  // the film's clock: timers and frames step only when told
  await p.clock.install({time: new Date(process.env.FILM_NOW || '2026-12-16T19:41:00')});
  await p.addInitScript(st => {
    window.webkit = {messageHandlers: {omfs: {postMessage() {}}}};   // the Mac app's bridge: saves go nowhere
    window.__OMFS_NATIVE_STATE = Object.assign({version: 1}, st);
  }, state);
  await p.goto(pathToFileURL(INDEX).href + '#' + HASH);
  for (let i = 0; i < 30; i++) { await p.clock.runFor(100); await p.waitForTimeout(40); }
  await p.evaluate(() => document.fonts.ready);
  const up = await p.evaluate(() => { const el = document.getElementById('scrub'); return !!el && !el.hidden; });
  console.log('door up:', up, '|', await p.evaluate(() => document.title + ' | ' + location.hash));
  await p.screenshot({path: path.join(OUT, 'door.png')});
  // Scrub in, pressed: the page's own door runs its cut and leaves the page
  await p.evaluate(() => document.getElementById('scGo').click());
  for (let i = 0; i < 25; i++) { await p.clock.runFor(100); await p.waitForTimeout(30); }
  await p.waitForTimeout(300);
  await p.screenshot({path: path.join(OUT, 'page.png')});
  await b.close();
})();
