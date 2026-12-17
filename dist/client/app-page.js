// The in-depth app pages: header, Apps menu, downloads, films, tabs and the local nav.
(() => {
  const byId = id => document.getElementById(id);
  const motion = matchMedia('(prefers-reduced-motion: reduce)');
  const current = document.body.dataset.app;
  document.documentElement.classList.add('js');

  // header: the orb, and a solid bar once the page moves
  const header = document.querySelector('header');
  try { const orb = mountArcheusOrb(byId('orb')); orb.setActive(true); } catch (e) {}
  const solid = () => header.classList.toggle('solid', scrollY > 10);
  addEventListener('scroll', solid, {passive: true}); solid();

  // Apps menu
  const nav = byId('navigation'), menu = byId('app-menu');
  const toggle = open => { nav.hidden = !open; menu.setAttribute('aria-expanded', String(open)); if (open) nav.querySelector('a').focus(); };
  menu.onclick = () => toggle(nav.hidden);
  for (const type of ['pointerdown', 'focusin'])
    document.addEventListener(type, ev => { if (!nav.hidden && !menu.contains(ev.target) && !nav.contains(ev.target)) toggle(false); });
  document.addEventListener('keydown', ev => { if (ev.key === 'Escape' && !nav.hidden) { toggle(false); menu.focus(); } });
  for (const a of nav.querySelectorAll('a')) if (a.getAttribute('href') === current + '.html') a.setAttribute('aria-current', 'page');

  // downloads: the same dialog as the homepage
  const names = {classroom: 'Classroom', 'deck-tutor': 'Deck Tutor', clinical: 'Clinical', residency: 'Residency', omfs: 'OMFS', ortho: 'ORTHO'};
  const ipad = new Set(['classroom', 'clinical', 'residency']);
  const dl = byId('downloads'), chosen = byId('chosen'), preview = byId('preview-link');
  function show() {
    const key = chosen.value;
    byId('chosen-icon').src = 'assets/' + key + '.png';
    preview.href = key + '.html';
    preview.textContent = key === current ? 'Back to ' + names[key] : 'Explore ' + names[key];
    const box = byId('platforms'); box.replaceChildren();
    for (const [kind, url] of Object.entries((window.downloadLinks || {})[key] || {})) {
      const row = document.createElement('div'); row.className = 'platform';
      const mac = kind === 'mac';
      row.innerHTML = mac ? '<strong>Download for Mac</strong>' : '<div><strong>App Store</strong><small>' + (ipad.has(key) ? 'iPhone &amp; iPad' : 'iPhone') + '</small></div>';
      if (url.trim()) { const a = document.createElement('a'); a.href = url; a.textContent = mac ? 'Download' : 'Open store'; row.append(a); }
      else { const s = document.createElement('small'); s.textContent = 'Preview only'; row.append(s); }
      box.append(row);
    }
  }
  for (const b of document.querySelectorAll('[data-download]'))
    b.onclick = () => { chosen.value = b.dataset.download || current; show(); dl.showModal(); };
  chosen.onchange = show;
  preview.onclick = ev => { if (chosen.value === current) { ev.preventDefault(); dl.close(); } };
  dl.querySelector('.close').onclick = () => dl.close();
  dl.addEventListener('click', ev => { if (ev.target === dl) dl.close(); });

  // films: poster and a play button, then the native controls
  for (const player of document.querySelectorAll('.pp-player')) {
    const video = player.querySelector('video'), play = player.querySelector('.pp-play');
    play.onclick = () => { player.classList.add('playing'); video.controls = true; video.play().catch(() => {}); video.focus(); };
    video.addEventListener('ended', () => { player.classList.remove('playing'); video.controls = false; video.load(); });
  }
  // only one film plays at a time
  document.addEventListener('play', ev => { for (const v of document.querySelectorAll('video')) if (v !== ev.target) v.pause(); }, true);

  // segmented tabs
  for (const seg of document.querySelectorAll('.pp-seg')) {
    const tabs = [...seg.querySelectorAll('button')], panes = [...seg.nextElementSibling.querySelectorAll('.pp-tab')];
    const pick = i => { tabs.forEach((t, k) => t.setAttribute('aria-selected', String(k === i))); panes.forEach((p, k) => p.classList.toggle('on', k === i)); };
    tabs.forEach((t, i) => {
      t.onclick = () => pick(i);
      t.onkeydown = ev => { const d = ev.key === 'ArrowRight' ? 1 : ev.key === 'ArrowLeft' ? -1 : 0; if (d) { const n = (i + d + tabs.length) % tabs.length; pick(n); tabs[n].focus(); } };
    });
  }

  // the local nav marks the section on screen
  const links = [...document.querySelectorAll('.pnav-links a')];
  const targets = links.map(a => document.querySelector(a.getAttribute('href'))).filter(Boolean);
  const mark = () => {
    let on = null;
    for (const t of targets) if (t.getBoundingClientRect().top < innerHeight * .4) on = t;
    for (const a of links) a.toggleAttribute('aria-current', !!on && a.getAttribute('href') === '#' + on.id);
  };
  addEventListener('scroll', mark, {passive: true}); mark();

  // sections rise in as they arrive
  if (motion.matches || !('IntersectionObserver' in window)) { for (const el of document.querySelectorAll('.reveal')) el.classList.add('seen'); return; }
  const io = new IntersectionObserver(entries => {
    for (const {isIntersecting, target} of entries) if (isIntersecting) { target.classList.add('seen'); io.unobserve(target); }
  }, {rootMargin: '0px 0px -12% 0px'});
  for (const el of document.querySelectorAll('.reveal')) io.observe(el);

  // a link straight to a section (omfs.html#all): keep it in view while the pictures above it load,
  // until the reader scrolls on their own
  // A section a link goes to skips its rise-in, so the jump measures it where it will stay.
  const settle = el => { if (el && el.matches('.reveal:not(.seen)')) { el.style.transition = 'none'; el.classList.add('seen'); el.offsetHeight; el.style.transition = ''; } };
  document.addEventListener('click', ev => { const a = ev.target.closest('a[href^="#"]'); if (a && a.hash.length > 1) settle(byId(decodeURIComponent(a.hash.slice(1)))); });
  const target = location.hash.length > 1 && byId(decodeURIComponent(location.hash.slice(1)));
  settle(target);
  if (target && 'ResizeObserver' in window) {
    const hold = new ResizeObserver(() => target.scrollIntoView({behavior: 'instant'}));
    const done = () => { hold.disconnect(); for (const t of ['wheel', 'touchstart', 'keydown', 'pointerdown']) removeEventListener(t, done); };
    for (const t of ['wheel', 'touchstart', 'keydown', 'pointerdown']) addEventListener(t, done, {passive: true});
    hold.observe(document.body); setTimeout(done, 4000);
  }
})();
