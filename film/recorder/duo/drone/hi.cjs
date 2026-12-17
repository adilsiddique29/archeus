// The Residency app's own page at the iPhone Duo's open size, rendered sharp (WAIT=ms to let it settle longer): node hi.cjs <index.html> <state.json> <hash> <out.png> <dpr> [w h posture]
const {chromium} = require('/Applications/ChatGPT.app/Contents/Resources/cua_node/lib/node_modules/playwright');
const {pathToFileURL} = require('node:url'); const fs = require('node:fs');
const [, , INDEX, STATE, HASH, OUT, DPR, VW = 951, VH = 669, POSTURE = 'open'] = process.argv;
const state = JSON.parse(fs.readFileSync(STATE, 'utf8'));
(async () => {
  const b = await chromium.launch({executablePath: '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'});
  const p = await b.newPage({viewport: {width: +VW, height: +VH}, deviceScaleFactor: +DPR, isMobile: true, hasTouch: true, colorScheme: 'dark'});
  await p.route(/^https?:/, r => r.abort());
  await p.addInitScript(([posture, st]) => {
    window.__ARW_HOST = {platform: 'iphone', posture, nativeDoor: true, nativeNav: true, noun: 'iPhone', ts: 1};
    window.webkit = {messageHandlers: {omfs: {postMessage() {}}}};
    window.__OMFS_NATIVE_STATE = Object.assign({version: 1}, st);
  }, [POSTURE, state]);
  await p.goto(pathToFileURL(INDEX).href + '#' + HASH); await p.waitForTimeout(+(process.env.WAIT || 1500));
  await p.screenshot({path: OUT}); console.log(await p.evaluate(() => document.title + ' | ' + location.hash));
  await b.close(); })();
