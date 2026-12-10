const {chromium} = require(process.env.PLAYWRIGHT);
const {pathToFileURL} = require('node:url');
const fs = require('node:fs');
const URL0 = pathToFileURL(process.argv[2]).href, OUT = process.argv[3], DPR = +process.argv[4];
(async () => {
  const browser = await chromium.launch({executablePath: '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'});
  const page = await browser.newPage({viewport: {width: 466, height: 678}, deviceScaleFactor: DPR, isMobile: true, hasTouch: true, colorScheme: 'dark'});
  await page.route(/^https?:/, r => r.abort());
  await page.addInitScript(() => {
    window.__ARW_HOST = {platform: 'iphone', posture: 'folded', nativeDoor: true, nativeNav: true, noun: 'iPhone', ts: 1};
    window.webkit = {messageHandlers: {omfs: {postMessage() {}}}};
    window.__OMFS_NATIVE_STATE = {version: 1, p: {}, settings: {weights: {}, checklist: null, rank: [], compare: []}, journal: {notes: []}, custom: {list: []}, profile: {}};
  });
  await page.goto(URL0 + '#map'); if (process.argv[5]) { await page.addStyleTag({content: 'svg.usmap{width:' + process.argv[5] + 'px !important;max-width:none !important;height:auto !important}'}); await page.evaluate(() => window.dispatchEvent(new Event('resize'))); } await page.waitForTimeout(800);
  const info = await page.evaluate(() => {
    const s = document.querySelector('svg.usmap'), r = s.getBoundingClientRect();
    const m = s.getScreenCTM();
    const dots = [...s.querySelectorAll('circle')].map(c => {
      const b = c.getBoundingClientRect();
      return {x: b.x + b.width / 2 - r.x, y: b.y + b.height / 2 - r.y, r: b.width / 2, fill: getComputedStyle(c).fill, cls: c.getAttribute('class')};
    });
    return {rect: [r.x, r.y, r.width, r.height], dots};
  });
  fs.writeFileSync(OUT + '.json', JSON.stringify(info));
  await page.locator('svg.usmap').screenshot({path: OUT, omitBackground: true});
  console.log(JSON.stringify(info.rect), info.dots.length);
  const fills = {}; for (const d of info.dots) fills[d.fill + ' ' + d.cls] = (fills[d.fill + ' ' + d.cls] || 0) + 1; console.log(fills);
  await browser.close();
})();
