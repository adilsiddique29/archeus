// Shared boot: starts the app's own server against a throwaway deck + record, opens it in headless Chrome.
const {chromium} = require(process.env.PLAYWRIGHT || 'playwright');
const {spawn} = require('node:child_process');
const net = require('node:net');
const path = require('node:path');
const HOME = process.env.HOME;
const APP = HOME + '/Library/Application Support/archeus Deck Tutor';
const PORT = +(process.env.FILM_PORT || 18893), ADDRESS = 'http://127.0.0.1:' + PORT + '/';
const wait = ms => new Promise(r => setTimeout(r, ms));
async function portUp() {
  for (let i = 0; i < 80; i++) {
    const ok = await new Promise(res => { const s = net.connect(PORT, '127.0.0.1'); s.on('connect', () => { s.destroy(); res(true); }); s.on('error', () => res(false)); });
    if (ok) return; await wait(250);
  }
  throw new Error('server did not start');
}
exports.boot = async function ({width = 1440, height = 900, dsf = 2, fakeClock = false, canned = false, consult = 'film'} = {}) {
  require('node:fs').rmSync(path.join(__dirname, 'state'), {recursive: true, force: true}); require('node:fs').mkdirSync(path.join(__dirname, 'state'));
  // canned: the app's own offline demo engine, with throwaway test keys in a throwaway state folder (nothing leaves the Mac)
  if (canned) require('node:fs').writeFileSync(path.join(__dirname, 'state', 'config.json'), JSON.stringify({claude_key: 'sk-ant-film-test-0000000000', groq_key: 'gsk_film_test_0000000000'}));
  // a made-up student, so no real name is ever on film
  require('node:fs').writeFileSync(path.join(__dirname, 'state/profiles.json'), JSON.stringify({v: 1, askAtLaunch: false, profiles: [{id: 'default', name: 'Maya', accent: '#1FBCF5', created: '2026-09-01T09:00:00', opened: '2026-12-10T09:00:00'}]}));
  const server = spawn('/usr/bin/python3', [APP + '/code/serve_tutor.py'], {
    env: {...process.env, TUTOR_DECK_DIR: path.join(__dirname, 'app'), TUTOR_STATE_DIR: path.join(__dirname, 'state'),
          TUTOR_FONTS: APP + '/code/fonts', TUTOR_PORT: String(PORT), TUTOR_ASSETS: path.join(__dirname, 'app/tutor_assets'),
          ...(canned ? {ARCHEUS_CANNED: '1', HTTPS_PROXY: 'http://127.0.0.1:9', HTTP_PROXY: 'http://127.0.0.1:9', https_proxy: 'http://127.0.0.1:9', http_proxy: 'http://127.0.0.1:9', NO_PROXY: '127.0.0.1,localhost'} : {})},
    stdio: ['ignore', 'pipe', 'pipe']});
  process.on('exit', () => { server.kill(); });   // however the recorder ends, its server ends too: the next run must not meet an old one
  let slog = ''; server.stdout.on('data', d => slog += d); server.stderr.on('data', d => slog += d);
  await portUp();
  const browser = await chromium.launch({executablePath: '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',
    args: ['--hide-scrollbars', '--disable-renderer-backgrounding', '--force-color-profile=srgb', '--force-device-scale-factor=1']});
  const page = await browser.newPage({viewport: {width, height}, screen: {width, height}, deviceScaleFactor: dsf, colorScheme: 'dark'});
  page.on('pageerror', e => console.log('pageerror:', String(e.message).slice(0, 300)));
  // nothing leaves this machine, and the mic / Siri / shell routes stay off
  await page.route(/.*/, route => {
    const u = route.request().url();
    if (!u.startsWith(ADDRESS)) return route.abort();
    if (/\/(wake|siri|bridge|shell|tts|voices?)\b/.test(new URL(u).pathname) || (!canned && /\/engine\b/.test(new URL(u).pathname))) return route.abort();
    // the panel's greeting without the other publishers it can open; the rest of the page is the app's own
    if (new URL(u).pathname === '/') return route.fetch().then(async f => route.fulfill({response: f, body: (await f.text())
      .replace(', or open the First Aid or Pathoma page it came from', '')}));
    return route.continue();
  });
  if (consult === 'film') await page.addInitScript(() => {
    const real = window.fetch.bind(window);
    window.fetch = function (resource, options) {
      const url = new URL(typeof resource === 'string' ? resource : resource.url, location.href);
      if (url.pathname === '/consult' && options && options.method === 'POST') {
        const stream = new ReadableStream({start(c) { window.__filmReply = c; }});
        return Promise.resolve(new Response(stream, {status: 200, headers: {'Content-Type': 'text/event-stream'}}));
      }
      return real(resource, options);
    };
  });
  await page.addInitScript(() => { try { localStorage.setItem('deckTutor.profiles', JSON.stringify({v: 1, askAtLaunch: false,
    profiles: [{id: 'default', name: 'Maya', accent: '#1FBCF5', created: null, opened: null}]})); } catch (e) {} });
  if (fakeClock) await page.clock.install({time: new Date('2026-12-10T09:41:00')});
  await page.goto(ADDRESS, {waitUntil: 'domcontentloaded'});
  const go = page.locator('#scGo');
  await go.waitFor({state: 'visible', timeout: 7000}).catch(() => {});
  if (await go.isVisible()) await go.click();
  await page.locator('#scrub').waitFor({state: 'hidden', timeout: 8000}).catch(e => console.log('scrub still up'));
  await page.evaluate(async () => { await document.fonts.ready; applyTheme('dark'); enterDeck(0); setExamDate('2027-01-22');
    // the app's own nudges (a tip, a reminder card, the answer held blurred until it is picked) stay out of the shot
    const st = document.createElement('style'); st.textContent = '#kbTip,#remember{display:none!important}.csl-num{text-decoration:none!important}.csl-hid{visibility:hidden}'; document.head.append(st); });
  await wait(6000);   // the "exam date set" note goes before anything is filmed
  await page.locator('#orbTap').waitFor({state: 'visible', timeout: 8000});
  const close = async () => { await browser.close(); server.kill(); };
  return {page, browser, server, close, log: () => slog, wait};
};
