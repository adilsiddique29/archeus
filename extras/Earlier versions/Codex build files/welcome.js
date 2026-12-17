(() => {
  const products = {
    omfs: {
      name: 'OMFS',
      siri: '“Summarize my last lecture in archeus OMFS.”',
      features: [
        ['book', 'Surgical library', 'Review anatomy, procedures, and reference material.'],
        ['layers', 'Your study decks', 'Work through surgical topics one deck at a time.'],
        ['chat', 'Ask archeus', 'Follow up on a question as you study.'],
      ],
      nextTitle: 'Scrub in.',
      nextDescription: 'The OMFS door brings you to your surgical library and study decks.',
    },
    dent: {
      name: 'Deck Tutor',
      siri: '“Explain this slide in archeus Deck Tutor.”',
      features: [
        ['layers', 'Your study decks', 'Pick a deck and work through it at your own pace.'],
        ['clock', 'Exam countdown', 'Keep your CBSE date in view as you prepare.'],
        ['chat', 'Ask archeus', 'Get help unpacking a question or explanation.'],
      ],
      nextTitle: 'Back to studying.',
      nextDescription: 'Pick up your last deck or choose what to review next.',
    },
    classroom: {
      name: 'Classroom',
      siri: '“Start speed review in archeus Classroom.”',
      features: [
        ['link', 'Pair with your Mac', 'Bring your classroom library to your phone.'],
        ['check', 'Lecture quizzes', 'Test what you remember and review the answers.'],
        ['bookmark', 'Bookmarks', 'Save questions you want to come back to.'],
      ],
      nextTitle: 'Pair with your Mac.',
      nextDescription: 'Pairing is the first step to opening your classroom library on your phone.',
    },
    clinical: {
      name: 'Clinical',
      siri: '“Ask the attending in archeus Clinical.”',
      features: [
        ['book', 'Procedure library', 'Find the procedure you’re working on.'],
        ['check', 'Chairside checklists', 'Follow the steps for setup and treatment.'],
        ['chat', 'Ask archeus', 'Look up a question without leaving your workflow.'],
      ],
      nextTitle: 'Choose a procedure.',
      nextDescription: 'The Clinical library is where you start a chairside checklist.',
    },
    residency: {
      name: 'Residency',
      siri: '“What’s my next deadline in archeus residency?”',
      features: [
        ['pin', 'Program tracker', 'Keep your program research and notes together.'],
        ['calendar', 'Deadlines and interviews', 'See what’s coming up across your programs.'],
        ['check', 'Application checklist', 'Track the work still ahead of you.'],
      ],
      nextTitle: 'Plan your next move.',
      nextDescription: 'Start with the programs on your list, then add the dates and tasks that matter.',
    },
  };

  const icons = {
    book: '<path d="M12 5.5C9.6 4 6.6 4 3.5 4.7v14c3.1-.7 6.1-.7 8.5.8 2.4-1.5 5.4-1.5 8.5-.8v-14c-3.1-.7-6.1-.7-8.5.8Zm0 0v14"/>',
    layers: '<path d="m12 3 9 5-9 5-9-5 9-5Zm-9 9 9 5 9-5m-18 4 9 5 9-5"/>',
    chat: '<path d="M20.5 12a8.5 7.6 0 0 1-11 7.25L5 21v-4.7A7.3 7.3 0 0 1 3.5 12a8.5 7.6 0 1 1 17 0Z"/>',
    clock: '<circle cx="12" cy="12" r="8.5"/><path d="M12 7.5v5l3 1.7"/>',
    link: '<path d="M9.8 14.2l4.4-4.4m-3.8-2.7 2.8-2.8a4.2 4.2 0 0 1 5.9 5.9l-2.8 2.8m-2.7 3.9-2.8 2.8a4.2 4.2 0 0 1-5.9-5.9l2.8-2.8"/>',
    check: '<path d="m4 7 1.8 1.8L9 5.5M12.5 7.5H20M4 14l1.8 1.8L9 12.5m3.5 2H20m-7.5 5H20"/>',
    bookmark: '<path d="M6.5 5a1.5 1.5 0 0 1 1.5-1.5h8A1.5 1.5 0 0 1 17.5 5v15l-5.5-3.6L6.5 20V5Z"/>',
    pin: '<path d="M18.5 10c0 4.9-6.5 10.6-6.5 10.6S5.5 14.9 5.5 10a6.5 6.5 0 0 1 13 0Z"/><circle cx="12" cy="10" r="2.1"/>',
    calendar: '<rect x="4" y="5.5" width="16" height="14" rx="2"/><path d="M8 3.5v4m8-4v4m-12 3h16m-11 4h.01m3.5 0h.01m3.5 0h.01"/>',
  };

  const scene = document.getElementById('scene');
  const stage = scene.querySelector('.stage');
  const switcher = scene.querySelector('.switcher');
  const appButtons = [...scene.querySelectorAll('[data-app]')];
  const welcome = document.getElementById('welcome');
  const overview = document.getElementById('overview');
  const welcomeTitle = document.getElementById('welcome-title');
  const overviewTitle = document.getElementById('overview-title');
  const motionButton = document.getElementById('motion-control');
  const motionLabel = document.getElementById('motion-label');
  const reducedMotion = matchMedia('(prefers-reduced-motion: reduce)');
  const picker = document.getElementById('app-picker');
  const menu = document.getElementById('app-list');
  const badge = document.getElementById('app-badge');
  const forward = scene.querySelector('[data-action="continue"]');
  const back = scene.querySelector('[data-action="back"]');
  const orb = window.mountArcheusOrb(document.getElementById('orb'));
  let appKey = 'omfs';
  let departure;
  let renderedKey;

  function renderProduct(key) {
    renderedKey = key;
    const product = products[key];
    document.title = `archeus · ${product.name}`;
    document.getElementById('app-name').textContent = product.name;
    overviewTitle.textContent = product.nextTitle;
    document.getElementById('overview-description').textContent = product.nextDescription;
    const activeButton = appButtons.find(button => button.dataset.app === key);
    const iconURL = activeButton.querySelector('img').src;
    document.getElementById('overview-icon').src = iconURL;
    badge.dataset.product = key;
    badge.src = iconURL;
    if (!reducedMotion.matches) {
      badge.animate([{opacity: 0}, {opacity: 1}], {duration: 240, easing: 'ease-out'});
    }

    const features = [...product.features, ['siri', 'Siri shortcuts', product.siri]];
    const featureRows = features.map(([icon, title, description]) => {
      const row = document.createElement('li');
      row.className = 'feature';
      row.setAttribute('data-rise', '');

      const symbol = document.createElement('span');
      symbol.className = 'feature-icon';
      symbol.setAttribute('aria-hidden', 'true');
      symbol.innerHTML = icon === 'siri'
        ? '<span class="glyph siri-symbol"></span>'
        : `<svg class="glyph" viewBox="0 0 24 24" aria-hidden="true">${icons[icon]}</svg>`;

      const copy = document.createElement('div');
      const name = document.createElement('b');
      const detail = document.createElement('p');
      name.textContent = title;
      detail.textContent = description;
      copy.append(name, detail);
      row.append(symbol, copy);
      return row;
    });

    document.getElementById('features').replaceChildren(...featureRows);
  }

  function setMotionLabel(isPlaying) {
    const label = isPlaying ? 'Skip intro' : 'Replay intro';
    motionLabel.textContent = label;
    motionButton.title = label;
    motionButton.setAttribute('aria-label', label);
  }

  function toggleMenu(open) {
    menu.hidden = !open;
    picker.setAttribute('aria-expanded', String(open));
    if (open) appButtons.find(button => button.dataset.app === appKey).focus();
  }

  function showView(phase, focus = false) {
    if (renderedKey !== appKey) renderProduct(appKey);
    const arriving = scene.dataset.phase === 'intro';
    const isOverview = phase === 'overview';
    scene.classList.toggle('returning', scene.dataset.phase === 'overview' && !isOverview);
    scene.classList.toggle('arriving', arriving);
    scene.dataset.phase = phase;
    orb.setActive(!isOverview);
    setMotionLabel(false);
    welcome.hidden = forward.hidden = isOverview;
    overview.hidden = back.hidden = !isOverview;

    const visibleView = isOverview ? overview : welcome;
    visibleView.classList.remove('is-entering');
    if (!reducedMotion.matches) {
      void visibleView.offsetWidth;
      visibleView.classList.add('is-entering');
    }
    if (focus) (isOverview ? overviewTitle : welcomeTitle).focus();
  }

  function changeView(phase, key) {
    departure?.cancel();
    const update = () => {
      showView(phase, !key);
    };
    if (reducedMotion.matches) return update();

    const samePage = phase === scene.dataset.phase;
    const outgoing = samePage ? welcome : stage;
    departure = outgoing.animate([{opacity: 1}, {opacity: 0}], {duration: 130, easing: 'ease-in'});
    departure.onfinish = update;
  }

  function playIntro() {
    if (reducedMotion.matches) return;
    departure?.cancel();
    toggleMenu(false);
    welcome.hidden = forward.hidden = false;
    overview.hidden = back.hidden = true;
    scene.classList.remove('arriving', 'returning', 'playing');
    scene.dataset.phase = 'intro';
    setMotionLabel(true);
    orb.setActive(false);
    void scene.offsetWidth;
    scene.classList.add('playing');
  }

  function skipIntro() {
    scene.classList.remove('playing');
    showView('welcome');
  }

  // Cue the text from the camera's animation clock, during the final dim.
  scene.querySelector('.intro-wash').addEventListener('animationend', () => {
    if (scene.dataset.phase === 'intro') showView('welcome');
  });

  motionButton.addEventListener('click', () => {
    if (scene.dataset.phase === 'intro') skipIntro();
    else playIntro();
  });
  forward.addEventListener('click', () => changeView('overview'));
  back.addEventListener('click', () => changeView('welcome'));
  picker.addEventListener('click', () => toggleMenu(menu.hidden));
  appButtons.forEach(button => button.addEventListener('click', () => {
    toggleMenu(false);
    picker.focus();
    if (button.dataset.app !== appKey || scene.dataset.phase !== 'welcome') {
      appKey = button.dataset.app;
      appButtons.forEach(option => option.setAttribute('aria-pressed', String(option === button)));
      changeView('welcome', appKey);
    }
  }));
  document.addEventListener('pointerdown', event => {
    if (!menu.hidden && !switcher.contains(event.target)) toggleMenu(false);
  });
  document.addEventListener('focusin', event => {
    if (!menu.hidden && !switcher.contains(event.target)) toggleMenu(false);
  });
  menu.addEventListener('keydown', event => {
    if (event.key !== 'ArrowUp' && event.key !== 'ArrowDown') return;
    event.preventDefault();
    const direction = event.key === 'ArrowUp' ? -1 : 1;
    const next = appButtons.indexOf(document.activeElement) + direction;
    appButtons[(next + appButtons.length) % appButtons.length].focus();
  });
  document.addEventListener('keydown', event => {
    if (event.key !== 'Escape') return;
    if (!menu.hidden) {
      toggleMenu(false);
      picker.focus();
    } else if (scene.dataset.phase === 'intro') skipIntro();
    else if (scene.dataset.phase === 'overview') changeView('welcome');
  });
  reducedMotion.addEventListener('change', () => {
    motionButton.hidden = reducedMotion.matches;
    if (reducedMotion.matches) {
      if (scene.dataset.phase === 'intro') skipIntro();
      scene.classList.remove('playing','arriving');
      welcome.classList.remove('is-entering');
      overview.classList.remove('is-entering');
    }
  });

  renderProduct(appKey);
  motionButton.hidden = reducedMotion.matches;
  if (!reducedMotion.matches) playIntro();
})();
