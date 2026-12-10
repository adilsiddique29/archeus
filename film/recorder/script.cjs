// What is asked and answered in the film (the answer is scripted; everything that draws it is the app).
exports.QUESTION = 'If afterload rises, what happens to ESV?';
exports.SEEDS = ['If afterload rises, what happens to ESV?', 'Walk me around the loop, one phase at a time.', 'What moves the ESPVR line?'];
const ANSWER = '**ESV rises.** With **preload** and **contractility** fixed, a higher **afterload** means the ventricle empties less, so **stroke volume** falls. [S1]\n\n'
  + '**On the loop:** the aortic valve opens at a higher pressure and closes sooner. The loop gets **taller and narrower**. [S1]\n\n'
  + '**The numbers:** EDV stays at 120 mL while ESV goes from 50 to 65 mL, so **each beat ejects less**. [S1]\n\n'
  + '**Exam trap:** this is **less emptying**, not extra filling. [S1]';
// stream it in word groups, never splitting a **term** or a [S1]
exports.CHUNKS = (() => { const toks = ANSWER.match(/\*\*[^*]+\*\*[.,:]?\s*|\[S1\]\s*|\S+\s*/g); const out = []; let cur = '';
  for (const k of toks) { cur += k; if (cur.length >= 11 || /\n/.test(k)) { out.push(cur); cur = ''; } } if (cur) out.push(cur); return out; })();
exports.SOURCE = {n: 1, src: 'deck', i: 1, key: 'film-pv-2', title: 'Afterload and ventricular emptying', unit: 'Cardiovascular physiology', nums: ['120', '50', '65']};
exports.NOTE = 'Afterload \u2191 \u2192 ESV \u2191 \u2192 stroke volume \u2193';
