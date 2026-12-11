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
