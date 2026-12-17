(() => {
  const byId = id => document.getElementById(id);
  const body = document.body;
  const motion = matchMedia('(prefers-reduced-motion: reduce)');
  const header = document.querySelector('header');
  const orb = mountArcheusOrb(byId('orb'));
  const skip = byId('skip');
  const hero = document.querySelector('.hero');
  function finish(early = false) {
    if (skip.hidden) return;
    if (early) hero.classList.remove('playing');
    skip.hidden = true;
    body.classList.remove('introducing');
    body.classList.add('opening-in');
    orb.setActive(true);
  }

  function play() {
    window.scrollTo({top:0,behavior:'instant'});
    hero.classList.remove('playing');
    body.classList.remove('opening-in');
    body.classList.add('introducing');
    skip.hidden = false;
    orb.setActive(false);
    void hero.offsetWidth;
    hero.classList.add('playing');
  }

  byId('replay').onclick = play;
  skip.onclick = () => finish(true);
  hero.querySelector('.intro-wash').addEventListener('animationend', () => finish());
  motion.addEventListener('change', () => {
    if (motion.matches) {
      finish(true);
      hero.classList.remove('playing');
    }
  });
  window.addEventListener('scroll', () => {
    if (scrollY > 24) finish(true);
    header.classList.toggle('solid',scrollY > 70);
  }, {passive:true});
  // The page opens straight onto the hero; the signature intro plays only on request.
  if (!motion.matches && !location.hash && scrollY < 2) body.classList.add('opening-in');

  const nav = byId('navigation');
  const menu = byId('app-menu');
  function toggle(open) {
    nav.hidden = !open;
    menu.setAttribute('aria-expanded',String(open));
    if (open) nav.querySelector('a').focus();
  }
  menu.onclick = () => toggle(nav.hidden);
  nav.onclick = () => toggle(false);
  for (const type of ['pointerdown','focusin']) {
    document.addEventListener(type, event => {
      if (!nav.hidden && !menu.contains(event.target) && !nav.contains(event.target)) toggle(false);
    });
  }
  document.addEventListener('keydown', event => {
    if (event.key !== 'Escape') return;
    finish(true);
    if (!nav.hidden) {
      toggle(false);
      menu.focus();
    }
  });

  const pair = document.querySelector('.pair');
  pair.onpointermove = event => {
    if (motion.matches || event.pointerType !== 'mouse') return;
    const rect = pair.getBoundingClientRect();
    const angle = 14 * ((event.clientX - rect.left) / rect.width - .5);
    pair.style.setProperty('--yaw', angle+'deg');
  };
  pair.onpointerleave = () => pair.style.removeProperty('--yaw');

  const observer = new IntersectionObserver(entries => {
    for (const {isIntersecting,target} of entries) {
      if (!isIntersecting) continue;
      target.classList.add('seen');
      observer.unobserve(target);
    }
  },{rootMargin:'0px 0px 8% 0px'});
  for (const section of document.querySelectorAll('.app,.voice,.tour,.sync,.journey,.closing,.pricing')) {
    section.classList.add('reveal');
    observer.observe(section);
  }

  const viewer = byId('viewer');
  const zoom = byId('zoom');
  const zoomBox = zoom.closest('.zoom-box');
  const stickyCopy = byId('sticky-copy');
  const caption = byId('caption');
  let gallery;
  const screens = app => Array.from(app.querySelectorAll('[data-shot]'));
  const selected = app => app.querySelector('[data-shot]:is([aria-expanded=true],[aria-pressed=true])');
  function fade(element) {
    if (!motion.matches) element.animate([{opacity:.15},{opacity:1}],{duration:340,easing:'ease-out'});
  }
  function select(app, button) {
    const image = app.querySelector('.screen img');
    const tour = app.classList.contains('tour');
    if (tour) app.querySelector('p').textContent = button.dataset.detail;
    if (app.id === 'annotations') {
      app.querySelector('.tools').hidden = button !== screens(app)[0];
      app.querySelector('.sticky-editor').hidden = button !== screens(app)[2];
    }
    for (const option of screens(app)) {
      option.setAttribute(tour ? 'aria-pressed' : 'aria-expanded',String(option === button));
    }
    image.src = button.dataset.shot;
    image.alt = app.dataset.name+' · '+button.textContent+' sample screen';
    fade(image);
  }
  function displayZoom() {
    zoomBox.classList.remove('large');
    zoom.setAttribute('aria-pressed','false');
    const button = selected(gallery);
    caption.textContent = gallery.dataset.name+' · '+button.textContent;
    zoom.alt = caption.textContent;
    zoom.classList.toggle('wide',gallery.matches('.desktop,.tour'));
    zoom.src = button.dataset.shot;
    stickyCopy.hidden = gallery.id !== 'annotations' || button !== screens(gallery)[2];
    if (!stickyCopy.hidden) {
      const note = document.createElement('div');
      note.className = 'sample-paper';
      note.style.cssText = editor.style.cssText;
      note.textContent = editor.value;
      stickyCopy.replaceChildren(note);
    }
    fade(zoom.parentElement);
  }
  for (const app of document.querySelectorAll('.app,.tour')) {
    for (const button of screens(app)) {
      button.onclick = () => {
        select(app,button);
        const display = app.querySelector('.display');
        if (display && innerWidth<=740 && display.getBoundingClientRect().top < 55) {
          display.scrollIntoView({block:'start'});
        }
      };
    }
    app.querySelector('[data-enlarge]').onclick = () => {
      gallery = app;
      displayZoom();
      viewer.showModal();
    };
  }
  function step(direction) {
    const list = screens(gallery);
    const index = list.indexOf(selected(gallery));
    select(gallery,list[(index+direction+list.length)%list.length]);
    displayZoom();
  }
  byId('next').onclick = () => step(1);
  byId('prev').onclick = () => step(-1);
  zoom.onclick = event => {
    const rect = zoom.getBoundingClientRect();
    const x = event.detail ? (event.clientX - rect.left) / rect.width : .5;
    const y = event.detail ? (event.clientY - rect.top) / rect.height : .5;
    const large = zoomBox.classList.toggle('large');
    zoom.setAttribute('aria-pressed',String(large));
    if (large) {
      zoomBox.scrollLeft = x * zoom.clientWidth - zoomBox.clientWidth / 2;
      zoomBox.scrollTop = y * zoom.clientHeight - zoomBox.clientHeight / 2;
    }
  };
  zoom.onkeydown = event => {
    if (event.key === ' ' || event.key === 'Enter') {
      event.preventDefault();
      zoom.click();
    }
  };
  viewer.addEventListener('keydown',event => {
    if (event.key==='ArrowRight') step(1);
    if (event.key==='ArrowLeft') step(-1);
  });
  let swipe;
  zoom.addEventListener('touchstart',event=> {
    swipe=event.touches.length===1 ? event.touches[0].clientX : null;
  },{passive:true});
  zoom.addEventListener('touchend',event=> {
    const dx = event.changedTouches[0].clientX-swipe;
    if (swipe!=null && Math.abs(dx)>46 && !zoomBox.classList.contains('large')) step(dx<0 ? 1 : -1);
  });
  for (const dialog of document.querySelectorAll('dialog')) {
    dialog.querySelector('.close').onclick = () => dialog.close();
    dialog.onclick = event => {
      if (event.target===dialog || event.target.classList.contains('zoom-box')) dialog.close();
    };
  }

  const slide = byId('annotations');
  const phrase = 'ventricular depolarization';
  const replies = {
    Explain:'Sample explanation · An electrical signal spreads through the ventricles, triggering their contraction.',
    'High-yield?':'Sample study prompt · Which part of the ECG represents ventricular depolarization? The QRS complex.',
    Flashcard:'Connect CBSE Tracker in Deck Tutor settings to turn selected text into a flashcard.',
    Read:'Read aloud · “' + phrase + '”',
    Note:'Slide notes preview · “' + phrase + '”'
  };
  for (const button of slide.querySelectorAll('[data-tool]')) {
    button.onclick = () => {
      const tool = button.dataset.tool;
      if (tool === 'Highlight') {
        const highlight = screens(slide)[1];
        select(slide,highlight);
        highlight.focus({preventScroll:true});
        return;
      }
      if (tool === 'Read' && window.speechSynthesis) {
        window.speechSynthesis.cancel();
        window.speechSynthesis.speak(new SpeechSynthesisUtterance(phrase));
      }
      const detail = slide.querySelector('p');
      detail.textContent = replies[tool];
      fade(detail);
      if (detail.getBoundingClientRect().top < header.offsetHeight) detail.scrollIntoView();
    };
  }
  const editor = slide.querySelector('textarea');
  for (const swatch of slide.querySelectorAll('[data-paper]')) {
    swatch.onclick = () => {
      editor.style.setProperty('--paper-color',swatch.dataset.paper);
      editor.style.color = swatch.dataset.paper === '#333b4a' ? '#fff' : '#262120';
      for (const choice of slide.querySelectorAll('[data-paper]')) {
        choice.setAttribute('aria-pressed',String(choice === swatch));
      }
    };
  }
  const duo = byId('duo');
  const fold = duo.querySelector('.fold-device');
  // Extrude the moving titanium edge along the measured contour of the inner bezel.
  const edge = fold.querySelector('.flap-edge');
  const corner = [[324,58],[260,61],[216,70],[168,90],[126,122],[91,166],[68,224],[60,278],[58,338]];
  const contour = corner.concat(corner.map(([x,y]) => [x,2247-y]).reverse());
  for (let index=1; index<contour.length; index++) {
    const [x,y] = contour[index-1];
    const dx = contour[index][0]-x;
    const dy = contour[index][1]-y;
    const strip = document.createElement('span');
    strip.style.left = (200*x/3093)+'%';
    strip.style.top = (100*y/2247)+'%';
    strip.style.height = (100*(Math.hypot(dx,dy)+2)/2247)+'%';
    strip.style.transform = 'rotateZ('+Math.atan2(-dx,dy)+'rad) rotateY(90deg)';
    if (dx === 0) strip.className = 'rail';
    edge.append(strip);
  }
  const views = duo.querySelectorAll('[data-fold]');
  function openFold(amount) {
    fold.style.setProperty('--progress',amount);
    for (const view of views) {
      view.setAttribute('aria-pressed',String(Number(view.dataset.fold) === Math.round(amount)));
    }
  }
  for (const view of views) {
    view.onclick = () => {
      fold.classList.add('manual');
      openFold(Number(view.dataset.fold));
    };
  }
  function trackFold() {
    if (motion.matches) return;
    const rect = duo.getBoundingClientRect();
    if (rect.top > innerHeight || rect.bottom < 0) {
      fold.classList.remove('manual');
      return;
    }
    if (fold.classList.contains('manual')) return;
    const travel = rect.height - duo.firstElementChild.offsetHeight;
    const start = header.offsetHeight;
    const pinnedTop = parseFloat(getComputedStyle(duo.firstElementChild).top);
    const distance = Math.max(1, travel - pinnedTop + start);
    const t = Math.max(0, Math.min(1, (start - rect.top) / (.85 * distance)));
    openFold(t * t * (3 - 2 * t));
  }
  window.addEventListener('scroll',trackFold,{passive:true});
  window.addEventListener('resize',trackFold);
  motion.addEventListener('change',trackFold);
  trackFold();

  const controls=document.querySelectorAll('[data-command]');
  for(const button of controls) {
    button.onclick=()=>{
      for(const control of controls) control.setAttribute('aria-pressed',String(control===button));
      const command=document.querySelector('.command');
      command.textContent='“'+button.dataset.command+'”';
      fade(command);
    };
  }

  const downloads=byId('downloads');
  const chosen=byId('chosen');
  const preview=byId('preview-link');
  function showLinks() {
    const key=chosen.value;
    const app=byId(key);
    byId('chosen-icon').src=app.querySelector('.logo').src;
    preview.href=key+'.html';
    preview.textContent='Explore '+app.dataset.name;
    const platforms=byId('platforms');
    platforms.replaceChildren();
    for(const [kind,url] of Object.entries(window.downloadLinks[key])) {
      const row=document.createElement('div');
      row.className='platform';
      const mac=kind==='mac';
      row.innerHTML=mac ? '<strong>Download for Mac</strong>' : '<div><strong>App Store</strong><small>'+ (app.querySelector('[data-platform=ipad]') ? 'iPhone &amp; iPad' : 'iPhone') +'</small></div>';
      if(url.trim()) {
        const link=document.createElement('a');
        link.href=url;
        link.textContent=mac ? 'Download' : 'Open store';
        row.append(link);
      } else {
        const note=document.createElement('small');
        note.textContent='Preview only';
        row.append(note);
      }
      platforms.append(row);
    }
  }
  for(const button of document.querySelectorAll('[data-download]')) {
    button.onclick=()=>{
      const visible=[...document.querySelectorAll('.app,.tour,.duo')].find(app=>{
        const rect=app.getBoundingClientRect();
        return rect.top<innerHeight/2 && rect.bottom>innerHeight/2;
      });
      const related = {annotations:'deck-tutor',lecture:'omfs',duo:'omfs'};
      chosen.value=button.dataset.download || related[visible?.id] || visible?.id || chosen.value;
      showLinks();
      downloads.showModal();
    };
  }
  chosen.onchange=showLinks;
  preview.onclick=()=>downloads.close();
})();
(() => {
  const play=document.getElementById('film-play');
  const player=document.getElementById('chat-film');
  const globe=mountArcheusOrb(document.getElementById('film-orb'));
  new IntersectionObserver(([entry])=>globe.setActive(entry.isIntersecting && !play.hidden)).observe(play);
  play.onclick=async()=>{
    play.hidden=true;
    player.hidden=false;
    globe.setActive(false);
    player.focus();
    try {await player.play();} catch {player.controls=true;}
  };
})();
(() => {
  // The journey film, the Deck Tutor tour, and the Residency, Deck Tutor and OMFS films on iPhone Duo: the poster is the button; the film takes its place on the first tap.
  for(const [button,film] of [['tour-play','tour-film'],['duo-play','duo-film'],['journey-play','journey-film-video'],['dt-duo-play','dt-duo-film'],['omfs-duo-play','omfs-duo-film']]) {
    const play=document.getElementById(button);
    const player=document.getElementById(film);
    if(!play||!player) continue;
    play.onclick=async()=>{
      play.hidden=true;
      player.hidden=false;
      player.focus();
      try {await player.play();} catch {player.controls=true;}
    };
  }
})();
(() => {
  // Yearly billing is ten months' price: two months free.
  const toggles=document.querySelectorAll('[data-billing]');
  const dollars=cents=>'$'+(cents/100).toFixed(2).replace(/\.00$/,'');
  function bill(period) {
    for(const toggle of toggles) toggle.setAttribute('aria-pressed',String(toggle.dataset.billing===period));
    for(const card of document.querySelectorAll('.plan[data-plan]')) {
      const monthly=Number(card.dataset.price);
      const yearly=period==='year';
      card.querySelector('[data-amount]').textContent=dollars(yearly ? Math.round(monthly*10/12) : monthly);
      card.querySelector('[data-unit]').textContent=yearly ? '/ month, billed yearly' : '/ month';
      card.querySelector('[data-note]').textContent=yearly ?
        dollars(monthly*10)+' a year' : dollars(Number(card.dataset.separate))+'/mo if bought separately';
    }
  }
  for(const toggle of toggles) toggle.onclick=()=>bill(toggle.dataset.billing);
})();
(() => {
  const mark=document.querySelector('.closing-orb');
  if(!mark) return;
  const closingOrb=mountArcheusOrb(mark);
  closingOrb.setActive(false);
  new IntersectionObserver(([entry])=>closingOrb.setActive(entry.isIntersecting)).observe(mark);
})();
(() => {
 const section=document.getElementById('siri');
 const light=section.querySelector('.siri-light');
 let bloom;
 function swell(){
   if(matchMedia('(prefers-reduced-motion: reduce)').matches)return;
   const current=getComputedStyle(light);
   const start={transform:current.transform,opacity:current.opacity};
   const peak=1.9 / (Number(current.scale.split(' ')[1]) || 1);
   bloom?.cancel();
   bloom=light.animate([start,
     {transform:'scaleY('+peak+')',opacity:1,offset:.28},
     {transform:'scaleY(1)',opacity:.78}],{duration:1550,easing:'ease-in-out'});
 }
 section.addEventListener('click',event=>{if(event.target.closest('button'))swell()});
 new IntersectionObserver(([entry])=>{
   const state=entry.isIntersecting?'running':'paused';
   light.style.animationPlayState=state;
   light.firstElementChild.style.animationPlayState=state;
 }).observe(section);
})();
