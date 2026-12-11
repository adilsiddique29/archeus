(() => {
  // "Watch the film" in the hero: scroll to the film, then start it as if its poster were tapped.
  for (const link of document.querySelectorAll('[data-watch]')) {
    link.addEventListener('click', event => {
      const poster = document.getElementById(link.dataset.watch);
      if (!poster) return;
      event.preventDefault();
      poster.closest('section').scrollIntoView({behavior: matchMedia('(prefers-reduced-motion: reduce)').matches ? 'auto' : 'smooth', block: 'center'});
      if (!poster.hidden) poster.click();
    });
  }
  // Feature tiles: the light follows the pointer.
  for (const tile of document.querySelectorAll('.tile')) {
    tile.addEventListener('pointermove', event => {
      const r = tile.getBoundingClientRect();
      tile.style.setProperty('--mx', (event.clientX - r.left) + 'px');
      tile.style.setProperty('--my', (event.clientY - r.top) + 'px');
    });
  }
  // The features section reveals like the others.
  const features = document.querySelector('.features');
  if (features && 'IntersectionObserver' in window) {
    features.classList.add('reveal');
    new IntersectionObserver((entries, observer) => {
      for (const entry of entries) if (entry.isIntersecting) { features.classList.add('seen'); observer.disconnect(); }
    }, {rootMargin: '0px 0px 8% 0px'}).observe(features);
  }
})();
(() => {
  // The Ask archeus tile: the live orb, drawn at full screen resolution, with the wave moving as if it were answering.
  const mark = document.getElementById('tile-orb');
  if (!mark || !window.mountArcheusOrb) return;
  const orb = mountArcheusOrb(mark, {
    maxScale: 3, maxPixels: 1600, speed: 0.34,
    level: t => 0.34 + 0.16 * Math.sin(t * 2.3) + 0.07 * Math.sin(t * 5.1 + 1.3),
  });
  orb.setActive(false);
  new IntersectionObserver(([entry]) => orb.setActive(entry.isIntersecting)).observe(mark);
})();
(() => {
  // Muse and Claude Duet: Connect, Ask, Check or undo, looping while on screen; each pass switches assistant.
  const demo = document.querySelector('.assist-demo');
  if (!demo) return;
  const tabs = [...document.querySelectorAll('.assist-switch [role=tab]')];
  const ask = demo.querySelector('.assist-ask');
  const typed = demo.querySelector('.assist-typed');
  const steps = [...demo.querySelectorAll('[data-go]')];
  const reduce = matchMedia('(prefers-reduced-motion: reduce)');
  const requests = {
    muse: 'Add a note to Tufts: ask about the OR schedule on interview day.',
    claude: 'Add a to-do for my Michigan externship: book housing by June 15.',
  };
  const durations = [3600, 6400, 5200];
  let who = 'muse', step = 0, timers = [], visible = false;

  const later = (fn, ms) => timers.push(setTimeout(fn, ms));
  const clear = () => { timers.forEach(clearTimeout); timers = []; };

  function setWho(next) {
    who = next;
    demo.dataset.who = who;
    tabs.forEach(t => t.setAttribute('aria-selected', String(t.dataset.who === who)));
  }

  function playAsk() {
    const text = requests[who];
    ask.classList.remove('typed', 'queued', 'done');
    if (reduce.matches) {
      typed.textContent = text;
      ask.classList.add('typed', 'queued', 'done');
      return;
    }
    typed.textContent = '';
    let i = 0;
    const tick = () => {
      typed.textContent = text.slice(0, ++i);
      if (i < text.length) later(tick, 26 + Math.random() * 34);
      else {
        ask.classList.add('typed');
        later(() => ask.classList.add('queued'), 420);
        later(() => ask.classList.add('done'), 1700);
      }
    };
    later(tick, 450);
  }

  function show(n, auto) {
    clear();
    step = n;
    demo.dataset.step = String(n);
    steps.forEach((b, i) => b.classList.toggle('assist-run', i === n));
    // restart the progress bar
    demo.classList.remove('playing'); void demo.offsetWidth;
    demo.style.setProperty('--dur', durations[n] + 'ms');
    if (n === 1) playAsk();
    if (!auto || reduce.matches || !visible) return;
    demo.classList.add('playing');
    later(() => {
      if (n < 2) show(n + 1, true);
      else { setWho(who === 'muse' ? 'claude' : 'muse'); show(0, true); }
    }, durations[n]);
  }

  steps.forEach((b, i) => b.addEventListener('click', () => show(i, true)));
  tabs.forEach(t => t.addEventListener('click', () => { setWho(t.dataset.who); show(0, true); }));
  new IntersectionObserver(([entry]) => {
    visible = entry.isIntersecting;
    if (visible) show(step, true); else { clear(); demo.classList.remove('playing'); }
  }, {threshold: 0.35}).observe(demo);
  show(0, false);
})();
