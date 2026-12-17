// The app pages, as views of this one file: #/deck-tutor opens Deck Tutor, #/deck-tutor/plans its pricing.
(() => {
  const byId = id => document.getElementById(id);
  const views = [...document.querySelectorAll('.app-view')];
  const home = byId('overview'), pages = byId('account-pages'), nav = byId('navigation');
  const motion = matchMedia('(prefers-reduced-motion: reduce)');
  document.documentElement.classList.add('js');
  let current = null;

  // films: poster and a play button, then the native controls
  for (const player of document.querySelectorAll('.app-view .pp-player')) {
    const video = player.querySelector('video'), play = player.querySelector('.pp-play');
    play.onclick = () => { player.classList.add('playing'); video.controls = true; video.play().catch(() => {}); video.focus(); };
    video.addEventListener('ended', () => { player.classList.remove('playing'); video.controls = false; video.load(); });
  }
  document.addEventListener('play', ev => { for (const v of document.querySelectorAll('video')) if (v !== ev.target) v.pause(); }, true);

  // segmented tabs
  for (const seg of document.querySelectorAll('.app-view .pp-seg')) {
    const tabs = [...seg.querySelectorAll('button')], panes = [...seg.nextElementSibling.querySelectorAll('.pp-tab')];
    const pick = i => { tabs.forEach((t, k) => t.setAttribute('aria-selected', String(k === i))); panes.forEach((p, k) => p.classList.toggle('on', k === i)); };
    tabs.forEach((t, i) => {
      t.onclick = () => pick(i);
      t.onkeydown = ev => { const d = ev.key === 'ArrowRight' ? 1 : ev.key === 'ArrowLeft' ? -1 : 0; if (d) { const n = (i + d + tabs.length) % tabs.length; pick(n); tabs[n].focus(); } };
    });
  }

  // sections rise in as they arrive
  const reveals = document.querySelectorAll('.app-view .reveal');
  if (motion.matches || !('IntersectionObserver' in window)) for (const el of reveals) el.classList.add('seen');
  else {
    const io = new IntersectionObserver(entries => {
      for (const {isIntersecting, target} of entries) if (isIntersecting) { target.classList.add('seen'); io.unobserve(target); }
    }, {rootMargin: '0px 0px -12% 0px'});
    for (const el of reveals) io.observe(el);
  }

  // the local nav marks the section on screen
  function mark() {
    if (!current) return;
    const links = [...current.querySelectorAll('.pnav-links a')];
    let on = null;
    for (const a of links) { const t = byId(a.getAttribute('href').replace(/^#\/([a-z-]+)\//, '$1--')); if (t && t.getBoundingClientRect().top < innerHeight * .4) on = a; }
    if (innerHeight + scrollY >= document.documentElement.scrollHeight - 4) on = links.at(-1);  // at the bottom: the last section
    for (const a of links) a.toggleAttribute('aria-current', a === on);
  }
  addEventListener('scroll', mark, {passive: true});

  const homeTitle = document.title;
  function route() {
    const m = location.hash.match(/^#\/([a-z-]+)(?:\/(.*))?$/);
    const view = m && byId('view-' + m[1]);
    if (nav) { nav.hidden = true; byId('app-menu')?.setAttribute('aria-expanded', 'false'); }
    if (!view) {
      if (!current) return;
      current.hidden = true; current = null;
      document.body.classList.remove('app-page'); document.body.style.removeProperty('--tint');
      for (const a of nav?.querySelectorAll('a') || []) a.removeAttribute('aria-current');
      if (pages.hidden) { home.hidden = false; document.title = homeTitle; (byId(location.hash.slice(1)) || byId('top')).scrollIntoView({behavior: 'instant'}); }
      return;
    }
    const skip = byId('skip'); if (skip && !skip.hidden) skip.click();
    const switched = current !== view;
    for (const v of views) v.hidden = v !== view;
    home.hidden = true; pages.hidden = true; current = view;
    document.body.classList.add('app-page'); document.body.style.setProperty('--tint', view.style.getPropertyValue('--tint'));
    document.title = view.dataset.title;
    for (const a of nav?.querySelectorAll('a') || []) a.toggleAttribute('aria-current', a.getAttribute('href') === '#/' + m[1]);
    const chosen = byId('chosen'); if (chosen) chosen.value = m[1];
    if (switched) for (const v of document.querySelectorAll('video')) v.pause();
    const target = m[2] && byId(m[1] + '--' + m[2]);
    if (target && target.matches('.reveal:not(.seen)')) { target.style.transition = 'none'; target.classList.add('seen'); target.offsetHeight; target.style.transition = ''; }  // no rise-in: land where it stays
    if (target) target.scrollIntoView({behavior: switched || motion.matches ? 'instant' : 'smooth'});
    else window.scrollTo({top: 0, behavior: 'instant'});
    mark();
  }
  addEventListener('hashchange', route);
  // a link to the place you're already on still moves you there
  document.addEventListener('click', ev => { const a = ev.target.closest('a[href^="#/"]'); if (a && a.getAttribute('href') === location.hash) { ev.preventDefault(); route(); } });
  route();
})();
