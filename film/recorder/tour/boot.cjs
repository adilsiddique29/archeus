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
// The app's own interpreter: only it has the speech framework that reaches the Siri voices (tts_siri.py).
const PY = '/Applications/archeus Deck Tutor.app/Contents/Frameworks/Python3.framework/Versions/3.9/bin/python3';
exports.boot = async function ({width = 1440, height = 900, dsf = 2, fakeClock = false, deck = 0, voice = false} = {}) {
  require('node:fs').rmSync(path.join(__dirname, 'state'), {recursive: true, force: true}); require('node:fs').mkdirSync(path.join(__dirname, 'state'));
  // a made-up student, so no real name is ever on film
  require('node:fs').writeFileSync(path.join(__dirname, 'state/profiles.json'), JSON.stringify({v: 1, askAtLaunch: false, profiles: [{id: 'default', name: 'Maya', accent: '#1FBCF5', created: '2026-09-01T09:00:00', opened: '2026-12-10T09:00:00'}]}));
  const server = spawn(require('node:fs').existsSync(PY) ? PY : '/usr/bin/python3', ['-s', process.env.FILM_SERVE || APP + '/code/serve_tutor.py'], {
    env: {...process.env, TUTOR_DECK_DIR: path.join(__dirname, 'app'), TUTOR_STATE_DIR: path.join(__dirname, 'state'),
          TUTOR_FONTS: APP + '/code/fonts', TUTOR_PORT: String(PORT), TUTOR_ASSETS: path.join(__dirname, 'app/tutor_assets')},
    stdio: ['ignore', 'pipe', 'pipe'], detached: true});   // its own process group: the interpreter can hand off to a child
  process.on('exit', () => { try { process.kill(-server.pid); } catch (e) { server.kill(); } });   // however the recorder ends, its server ends too: the next run must not meet an old one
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
    if ((voice ? /\/(wake|siri|bridge|shell|voices?|engine)\b/ : /\/(wake|siri|bridge|shell|tts|voices?|engine)\b/).test(new URL(u).pathname)) return route.abort();
    return route.continue();
  });
  await page.addInitScript(() => {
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
  // the page paints its cached profile list (or, with none, its owner's name) until the server's arrives: cache Maya's
  await page.addInitScript(() => { try { localStorage.setItem('deckTutor.profiles', JSON.stringify({v: 1, askAtLaunch: false,
    profiles: [{id: 'default', name: 'Maya', accent: '#1FBCF5', created: null, opened: null}]})); } catch (e) {} });
  // As the Mac app's shell does: the page is told it sits under the window's title bar, so its corner buttons drop below the
  // window controls. FILM_MACWIN=0 leaves it a plain page (the tour, whose window has no controls).
  if (process.env.FILM_MACWIN !== '0') await page.addInitScript(() => { const tag = () => { const e = document.documentElement; if (e) e.classList.add('macwin'); return !!e; };
    if (!tag()) new MutationObserver((m, o) => { if (tag()) o.disconnect(); }).observe(document, {childList: true}); });
  if (fakeClock) await page.clock.install({time: new Date(process.env.FILM_NOW || '2026-12-10T09:41:00')});   // FILM_NOW: another film day
  await page.goto(ADDRESS, {waitUntil: 'domcontentloaded'});
  const go = page.locator('#scGo');
  await go.waitFor({state: 'visible', timeout: 7000}).catch(() => {});
  if (await go.isVisible()) await go.click();
  await page.locator('#scrub').waitFor({state: 'hidden', timeout: 8000}).catch(e => console.log('scrub still up'));
  await page.evaluate(async d => { await document.fonts.ready; applyTheme('dark'); enterDeck(d); }, deck);
  await page.locator('#orbTap').waitFor({state: 'visible', timeout: 8000});
  const close = async () => { await browser.close(); try { process.kill(-server.pid); } catch (e) { server.kill(); } };
  return {page, browser, server, close, log: () => slog, wait};
};
