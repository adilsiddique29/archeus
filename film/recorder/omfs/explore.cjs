// Look around the OMFS page: screenshots of home and the IAN slide, and the ids of the controls.
const {boot} = require('./boot.cjs');
const OUT = process.argv[2];
(async () => {
  const b = await boot({dsf: 1});
  const {page} = b;
  try {
    await page.waitForTimeout(1500);
    await page.screenshot({path: OUT + '/x-first.png'});
    const info = await page.evaluate(() => ({
      fns: ['goHome', 'enterDeck', 'go', 'applyTheme'].map(f => f + ':' + typeof window[f]),
      slides: typeof SLIDES !== 'undefined' ? SLIDES.length : -1,
      ian: typeof SLIDES !== 'undefined' ? SLIDES.findIndex(s => s.title === 'The Inferior Alveolar Nerve in Mandibular Surgery') : -1,
      ids: [...document.querySelectorAll('[id]')].filter(e => e.offsetParent).map(e => e.id).slice(0, 200)}));
    console.log(JSON.stringify(info));
    if (info.ian >= 0) { await page.evaluate(i => enterDeck(i), info.ian); await page.waitForTimeout(1500); await page.screenshot({path: OUT + '/x-ian.png'});
      console.log(JSON.stringify(await page.evaluate(() => [...document.querySelectorAll('[id]')].filter(e => e.offsetParent).map(e => e.id)))); }
  } finally { console.log(b.log().slice(-1500)); await b.close(); }
})().catch(e => { console.error(e); process.exit(1); });
