// Boots the OMFS app for the journey film: the installed app's own server and page (read only) through serve.py, against
// the throwaway deck deck.py builds (the app's slides, no textbook picture) and a throwaway state, in headless Chrome.
// Nothing leaves this machine. Where: $OMFS_FILM_DIR (deck/ from deck.py; state/ is made here).
const {chromium} = require(process.env.PLAYWRIGHT || 'playwright');
const {spawn} = require('node:child_process');
const fs = require('node:fs'), net = require('node:net'), path = require('node:path');
const HOME = process.env.HOME;
const APP = HOME + '/Library/Application Support/archeus OMFS';
const DIR = process.env.OMFS_FILM_DIR, PORT = +(process.env.FILM_PORT || 18894), ADDRESS = 'http://127.0.0.1:' + PORT + '/';
const wait = ms => new Promise(r => setTimeout(r, ms));
async function portUp() {
  for (let i = 0; i < 80; i++) {
    const ok = await new Promise(res => { const s = net.connect(PORT, '127.0.0.1'); s.on('connect', () => { s.destroy(); res(true); }); s.on('error', () => res(false)); });
    if (ok) return; await wait(250);
  }
  throw new Error('server did not start');
}
exports.ADDRESS = ADDRESS;
exports.boot = async function ({width = 1280, height = 800, dsf = 2, fakeClock = false, slide = null} = {}) {
  const state = path.join(DIR, 'state');
  fs.rmSync(state, {recursive: true, force: true}); fs.mkdirSync(state, {recursive: true});
  // a made-up student, so no real name is ever on film
  fs.writeFileSync(path.join(state, 'profiles.json'), JSON.stringify({current: 'default', askAtLaunch: false,
    profiles: [{id: 'default', name: 'Maya', accent: '#1FBCF5', created: 0, opened: '2026-12-10T09:00:00'}]}));
  const server = spawn('/usr/bin/python3', ['-s', path.join(__dirname, 'serve.py')], {
    env: {...process.env, TUTOR_DECK_DIR: path.join(DIR, 'deck'), TUTOR_STATE_DIR: state, TUTOR_FONTS: APP + '/code/fonts',
          TUTOR_PORT: String(PORT), TUTOR_ASSETS: path.join(DIR, 'deck/omfs_assets'), OMFS_LEC_SELFTEST: '0'},
    stdio: ['ignore', 'pipe', 'pipe'], detached: true});   // its own process group: the interpreter can hand off to a child
  process.on('exit', () => { try { process.kill(-server.pid); } catch (e) { server.kill(); } });   // however the recorder ends, its server ends too: the next run must not meet an old one
  let slog = ''; server.stdout.on('data', d => slog += d); server.stderr.on('data', d => slog += d);
  try { await portUp(); } catch (e) { console.log(slog); throw e; }
  const browser = await chromium.launch({executablePath: '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',
    args: ['--hide-scrollbars', '--disable-renderer-backgrounding', '--force-color-profile=srgb', '--force-device-scale-factor=1']});
  const page = await browser.newPage({viewport: {width, height}, screen: {width, height}, deviceScaleFactor: dsf, colorScheme: 'dark'});
  page.on('pageerror', e => console.log('pageerror:', String(e.message).slice(0, 300)));
  await page.route(/.*/, route => {
    const u = route.request().url();
    if (!u.startsWith(ADDRESS)) return route.abort();
    if (/\/(wake|siri|bridge|shell|tts|voices?|engine)\b/.test(new URL(u).pathname)) return route.abort();
    return route.continue();
  });
  // Ask archeus: the film writes the reply into the app's own stream (window.__filmReply), nothing reaches a model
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
  await page.locator('#scrub').waitFor({state: 'hidden', timeout: 8000}).catch(() => console.log('scrub still up'));
  await page.evaluate(async () => { await document.fonts.ready; applyTheme('dark'); });
  const close = async () => { await browser.close(); try { process.kill(-server.pid); } catch (e) { server.kill(); } };
  return {page, browser, server, close, log: () => slog, wait};
};
