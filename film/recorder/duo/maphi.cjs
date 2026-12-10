// The app's own map SVG, rendered sharp: node maphi2.cjs <index.html> <out.png> <DPR> <svg css width> <viewport w> <viewport h> <posture> <state.json> [mylist]
const {chromium} = require(process.env.PLAYWRIGHT);
const {pathToFileURL} = require('node:url');
const fs = require('node:fs');
const [, , INDEX, OUT, DPR, SVGW, VW, VH, POSTURE, STATE, MINE] = process.argv;
const state = JSON.parse(fs.readFileSync(STATE, 'utf8'));
(async () => {
  const browser = await chromium.launch({executablePath: '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'});
  const page = await browser.newPage({viewport: {width: +VW, height: +VH}, deviceScaleFactor: +DPR, isMobile: true, hasTouch: true, colorScheme: 'dark'});
  await page.route(/^https?:/, r => r.abort());
  await page.addInitScript(([posture, st]) => {
    window.__ARW_HOST = {platform: 'iphone', posture, nativeDoor: true, nativeNav: true, noun: 'iPhone', ts: 1};
    window.webkit = {messageHandlers: {omfs: {postMessage() {}}}};
    window.__OMFS_NATIVE_STATE = Object.assign({version: 1}, st);
  }, [POSTURE, state]);
  await page.goto(pathToFileURL(INDEX).href + '#map');
  await page.waitForTimeout(600);
  if (MINE === 'mylist') { await page.locator('label:has(#map-mine)').first().click(); await page.waitForTimeout(500); }
  await page.addStyleTag({content: 'svg.usmap{width:' + SVGW + 'px !important;max-width:none !important;height:auto !important}'});
  // Only the map's own shapes: the card and page backgrounds behind the SVG are made transparent, so the image lays over
  // the screen's real card colour without adding a second layer of it.
  await page.addStyleTag({content: 'html,body,*:not(svg):not(svg *){background:transparent !important;background-image:none !important;box-shadow:none !important;backdrop-filter:none !important;-webkit-backdrop-filter:none !important}'});
  await page.evaluate(() => window.dispatchEvent(new Event('resize')));
  await page.waitForTimeout(900);
  const info = await page.evaluate(() => {
    const s = document.querySelector('svg.usmap'), r = s.getBoundingClientRect();
    const dots = [...s.querySelectorAll('circle')].map(c => {
      const b = c.getBoundingClientRect();
      return {x: b.x + b.width / 2 - r.x, y: b.y + b.height / 2 - r.y, r: b.width / 2, fill: getComputedStyle(c).fill, cls: c.getAttribute('class')};
    });
    return {rect: [r.x, r.y, r.width, r.height], dots};
  });
  fs.writeFileSync(OUT + '.json', JSON.stringify(info));
  await page.locator('svg.usmap').screenshot({path: OUT, omitBackground: true});
  const kinds = {}; for (const d of info.dots) kinds[d.cls] = (kinds[d.cls] || 0) + 1;
  console.log(JSON.stringify(info.rect), JSON.stringify(kinds));
  await browser.close();
})();
