// Timefold: the feature page. A live night sky with the study days cascading under it (three.js), the real app
// scrubbed by scroll, and a calendar that turns like a book. The days and slides are the app's own sample content.
const $ = (s, r = document) => r.querySelector(s);
const $$ = (s, r = document) => [...r.querySelectorAll(s)];
const clamp = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x));
const mix = (a, b, t) => a + (b - a) * t;
const smooth = (a, b, x) => { const t = clamp((x - a) / (b - a)); return t * t * (3 - 2 * t); };
const reduce = matchMedia('(prefers-reduced-motion: reduce)').matches;

// header
const bar = $('#bar');
const solid = () => bar.classList.toggle('solid', scrollY > 40);
addEventListener('scroll', solid, {passive: true}); solid();
try { mountArcheusOrb($('#orb')).setActive(true); } catch (e) {}

// progress of the page through a tall section: 0 when its top meets the viewport top, 1 when its bottom meets the viewport bottom
const progress = el => { const r = el.getBoundingClientRect(); return clamp(-r.top / Math.max(1, r.height - innerHeight)); };

/* ------------------------------------------------------------------ the days (sample content, as in the app's demo) */
const DECK = ['#1FBCF5', '#9B87FF', '#5CE08F', '#FF8296', '#FFB547', '#FF8A4D', '#7DD3FC', '#F472B6', '#34D3B4', '#C4A1FF'];
const SLIDES = [
  ['GLOSSECTOMY', 'Midline Glossectomy for Apnoea — A Different Operation', 'The tongue obstructs the retrolingual space through glossoptosis…', 1],
  ['TIBIAL GRAFT', 'The Cancellous Graft Clock — Week 2 to 8, and 6 Months', 'Autogenous marrow carries both osteocompetent marrow stem cells…', 0],
  ['NOE FRACTURES', 'Transnasal Wiring — Posterior and Superior, Every Time', 'The wire must draw the canthus posterior and superior to the lacrimal…', 9],
  ['COMPLICATIONS', 'The Alar Base and Upper Lip — the Bill You Always Pay', 'Every maxillary osteotomy widens the alar base, because getting to…', 7],
  ['FRONTAL SINUS FRACTURES', 'Classifying the Fracture — Gonty and the Rest', 'Anterior table, posterior table, and the nasofrontal outflow tract…', 0],
  ['CHEILORHINOPLASTY', 'Ten Weeks or Three Months — When to Repair the Lip', 'The rule of tens, and what has replaced it…', 3],
  ['ARTHROSCOPY (BASIC)', 'Am I in the Joint? — Confirmations, Errors, and Fixes', 'Fluid return, free movement of the scope, and the view of the disc…', 2],
  ['LE FORT OSTEOTOMY', 'Virtual Planning — Guides, Splints and the Final Bite', 'Plan in the computer, transfer with splints and guides…', 3],
  ['NECK INFECTIONS', 'The Airway Tells You Before It Fails', 'Voice change, drooling and trismus come before stridor…', 8],
  ['GLOSSECTOMY', 'The Glossectomy Defect — Sizing What You Replace', 'Bulk, mobility and sensation: which one the flap must give back…', 1],
];
const QUESTIONS = [
  ['4:55 PM', 'Give me a quick way to remember The Coronal Incision — Where to Put It, How Far Down.'],
  ['8:07 PM', 'Summarize Medial Wall — Lamina Papyracea and the Ethmoidal Foramina in three lines.'],
  ['1:55 PM', 'What’s the one thing to remember about Overgrowth, Resorption, Re-ankylosis — How It Fails?'],
  ['2:56 PM', 'How does Working Inside the Orbit — Limits and Tissue Handling differ from Secondary Deformity and the Staged Rhinoplasty Ladder?'],
  ['1:58 PM', 'What’s the one thing to remember about Breaking Loculations, Securing Drains, and Getting Them Home?'],
];
// [month, day, slides, questions]: December 2026 is 7 days, 121 slides; November 24 days, 614 slides, 27 questions on 15 days
const DAYS = [
  [12, 17, 38, 3], [12, 15, 8, 0], [12, 13, 27, 2], [12, 12, 10, 0], [12, 3, 17, 1], [12, 2, 10, 0], [12, 1, 11, 1],
  [11, 30, 17, 1], [11, 29, 47, 1], [11, 28, 49, 2], [11, 27, 37, 0], [11, 26, 24, 3], [11, 24, 15, 0], [11, 23, 35, 2],
  [11, 22, 29, 1], [11, 21, 37, 4], [11, 20, 21, 0], [11, 18, 13, 1], [11, 17, 24, 2], [11, 16, 14, 0], [11, 15, 27, 3],
  [11, 14, 20, 0], [11, 12, 19, 2], [11, 11, 7, 0], [11, 10, 16, 1], [11, 9, 36, 2], [11, 8, 46, 0], [11, 6, 21, 1],
  [11, 5, 31, 0], [11, 4, 19, 1], [11, 3, 10, 0],
];
const WD = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
const MONTH = {12: ['December', 'Dec', '7 days · 121 slides · 2 h 27 min'], 11: ['November', 'Nov', '24 days · 614 slides · 12 h 17 min']};
const qLine = m => { const d = DAYS.filter(x => x[0] === m && x[3]); return d.reduce((a, x) => a + x[3], 0) + ' questions · ' + d.length + ' days'; };

/* ------------------------------------------------------------------ 1. hero: three.js */
const hero = $('#top'), stage = $('.hero-stage'), title = $('#heroTitle'), year = $('#year'), labelsBox = $('#labels');
const sw = $('#switch'), lens = $('#lens'), swWrap = $('#switchWrap');
let side = 0, sideV = 0, sideTarget = 0, held = false;

function placeLens(s) {
  const [a, b] = $$('button', sw);
  const x = mix(a.offsetLeft, b.offsetLeft, s), w = mix(a.offsetWidth, b.offsetWidth, s);
  lens.style.width = w + 'px'; lens.style.transform = `translateX(${x - 5}px)` + (held ? ' scale(1.06)' : '');
  a.setAttribute('aria-pressed', String(s < .5)); b.setAttribute('aria-pressed', String(s >= .5));
}
// press and hold the switch for a quarter second, then slide: the cards turn with the finger. A tap just turns them.
(() => {
  let timer = 0, down = null;
  const frac = ev => { const r = sw.getBoundingClientRect(), [a, b] = $$('button', sw);
    return clamp((ev.clientX - r.left - a.offsetWidth / 2) / (b.offsetLeft + b.offsetWidth / 2 - a.offsetWidth / 2)); };
  sw.addEventListener('pointerdown', ev => {
    down = ev; sw.setPointerCapture(ev.pointerId);
    timer = setTimeout(() => { held = true; sw.classList.add('held'); sideTarget = frac(ev); navigator.vibrate?.(8); }, 250);
  });
  sw.addEventListener('pointermove', ev => { if (held) sideTarget = frac(ev); });
  const up = ev => {
    clearTimeout(timer);
    if (!down) return;
    if (held) sideTarget = sideTarget > .5 ? 1 : 0;
    else { const btn = document.elementFromPoint(ev.clientX, ev.clientY)?.closest('button'); if (btn && sw.contains(btn)) sideTarget = +btn.dataset.side; }
    held = false; down = null; sw.classList.remove('held');
  };
  sw.addEventListener('pointerup', up); sw.addEventListener('pointercancel', up);
  for (const b of $$('button', sw)) b.addEventListener('keydown', ev => { if (ev.key === 'Enter' || ev.key === ' ') { ev.preventDefault(); sideTarget = +b.dataset.side; } });
})();

async function sky() {
  let THREE;
  try { THREE = await import('three'); } catch (e) { stage.classList.add('no-gl'); year.style.opacity = 0; return; }
  const canvas = $('#sky');
  const renderer = new THREE.WebGLRenderer({canvas, antialias: true, alpha: true, powerPreference: 'high-performance'});
  renderer.setPixelRatio(Math.min(devicePixelRatio, 2));
  renderer.outputColorSpace = THREE.SRGBColorSpace;
  renderer.toneMapping = THREE.ACESFilmicToneMapping; renderer.toneMappingExposure = 1.05;
  renderer.shadowMap.enabled = true; renderer.shadowMap.type = THREE.VSMShadowMap;
  const scene = new THREE.Scene();
  const camera = new THREE.PerspectiveCamera(30, 1, .1, 120);
  const FLOOR = -2.9;

  // stars: twinkling points on a deep shell behind everything
  {
    const n = 2600, pos = new Float32Array(n * 3), seed = new Float32Array(n), tint = new Float32Array(n * 3);
    for (let i = 0; i < n; i++) {
      const u = Math.random() * 2 - 1, a = Math.random() * Math.PI * 2, r = 34 + Math.random() * 30;
      pos[i * 3] = Math.sqrt(1 - u * u) * Math.cos(a) * r; pos[i * 3 + 1] = Math.abs(u) * r * .75 - 4; pos[i * 3 + 2] = -Math.abs(Math.sqrt(1 - u * u) * Math.sin(a) * r) - 6;
      seed[i] = Math.random();
      const c = new THREE.Color().setHSL(.55 + Math.random() * .2, .5, .78 + Math.random() * .2);
      tint.set([c.r, c.g, c.b], i * 3);
    }
    const g = new THREE.BufferGeometry();
    g.setAttribute('position', new THREE.BufferAttribute(pos, 3)); g.setAttribute('seed', new THREE.BufferAttribute(seed, 1)); g.setAttribute('tint', new THREE.BufferAttribute(tint, 3));
    const m = new THREE.ShaderMaterial({transparent: true, depthWrite: false, blending: THREE.AdditiveBlending,
      uniforms: {t: {value: 0}, px: {value: renderer.getPixelRatio()}},
      vertexShader: `attribute float seed; attribute vec3 tint; uniform float t, px; varying float a; varying vec3 c;
        void main(){ vec4 mv = modelViewMatrix * vec4(position,1.); gl_Position = projectionMatrix * mv;
          a = .35 + .65 * (.5 + .5 * sin(t * (.6 + seed * 1.8) + seed * 40.)); c = tint;
          gl_PointSize = px * (1. + seed * seed * 2.6); }`,
      fragmentShader: `varying float a; varying vec3 c; void main(){ float d = length(gl_PointCoord - .5); if (d > .5) discard;
          gl_FragColor = vec4(c, a * smoothstep(.5, .0, d)); }`});
    const stars = new THREE.Points(g, m); stars.name = 'stars'; scene.add(stars);
  }
  // nebula: soft cyan and violet light far behind
  const glow = (r, g, b, a) => { const c = document.createElement('canvas'); c.width = c.height = 256; const x = c.getContext('2d');
    const gr = x.createRadialGradient(128, 128, 0, 128, 128, 128); gr.addColorStop(0, `rgba(${r},${g},${b},${a})`); gr.addColorStop(1, `rgba(${r},${g},${b},0)`);
    x.fillStyle = gr; x.fillRect(0, 0, 256, 256); const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace; return t; };
  const nebula = [];
  for (const [col, x, y, z, s] of [[[31, 188, 245, .5], -9, 5, -30, 30], [[155, 135, 255, .55], 10, 7, -32, 34], [[110, 80, 200, .35], 2, -2, -26, 26]]) {
    const p = new THREE.Mesh(new THREE.PlaneGeometry(s, s * .6), new THREE.MeshBasicMaterial({map: glow(...col), transparent: true, depthWrite: false, blending: THREE.AdditiveBlending, opacity: .55}));
    p.position.set(x, y, z); scene.add(p); nebula.push(p);
  }
  // the app's own neon line art, faint, far back (Timefold's Study Desk scene)
  new THREE.TextureLoader().load('assets/timefold/art/timefold-scene-study-desk.svg', t => {
    t.colorSpace = THREE.SRGBColorSpace;
    const art = new THREE.Mesh(new THREE.PlaneGeometry(22, 22), new THREE.MeshBasicMaterial({map: t, transparent: true, opacity: .045, depthWrite: false, blending: THREE.AdditiveBlending}));
    art.position.set(-3, .5, -18); scene.add(art);
  });

  // the floor the days fall to: it takes their shadows, with a faint pool of sky light on it
  const floor = new THREE.Mesh(new THREE.PlaneGeometry(60, 60), new THREE.ShadowMaterial({opacity: .5}));
  floor.rotation.x = -Math.PI / 2; floor.position.y = FLOOR; floor.receiveShadow = true; scene.add(floor);
  const pool = new THREE.Mesh(new THREE.PlaneGeometry(26, 14), new THREE.MeshBasicMaterial({map: glow(60, 110, 190, .32), transparent: true, depthWrite: false, blending: THREE.AdditiveBlending}));
  pool.rotation.x = -Math.PI / 2; pool.position.set(1.5, FLOOR + .002, -2); scene.add(pool);

  // light: a cool sky fill, one key from above and in front (it casts the shadows), a violet rim from behind
  scene.add(new THREE.HemisphereLight(0xb9d4f2, 0x0b1018, 1.05));
  const key = new THREE.DirectionalLight(0xffffff, 2.4);
  key.position.set(-3.5, 9, 7); key.target.position.set(1.2, FLOOR, -1); scene.add(key, key.target);
  key.castShadow = true; key.shadow.mapSize.set(2048, 2048); key.shadow.bias = -.0004; key.shadow.normalBias = .02; key.shadow.radius = 16; key.shadow.blurSamples = 24;
  Object.assign(key.shadow.camera, {left: -9, right: 9, top: 9, bottom: -9, near: 1, far: 30}); key.shadow.camera.updateProjectionMatrix();
  const rim = new THREE.DirectionalLight(0x9b87ff, 1.6); rim.position.set(4, 3, -8); scene.add(rim);
  const rim2 = new THREE.DirectionalLight(0x1fbcf5, .9); rim2.position.set(-6, -1, -6); scene.add(rim2);

  // the cards
  await Promise.all([document.fonts.load('500 40px FK'), document.fonts.load('600 40px FK'), document.fonts.load('400 20px FK')]).catch(() => {});
  const W = 1.6, H = W * 1.12, R = .1, T = .034;
  const rounded = (w, h, r) => { const s = new THREE.Shape(), x = -w / 2, y = -h / 2;
    s.moveTo(x + r, y); s.lineTo(x + w - r, y); s.quadraticCurveTo(x + w, y, x + w, y + r); s.lineTo(x + w, y + h - r); s.quadraticCurveTo(x + w, y + h, x + w - r, y + h);
    s.lineTo(x + r, y + h); s.quadraticCurveTo(x, y + h, x, y + h - r); s.lineTo(x, y + r); s.quadraticCurveTo(x, y, x + r, y); return s; };
  const bodyGeo = new THREE.ExtrudeGeometry(rounded(W, H, R), {depth: T, bevelEnabled: true, bevelThickness: .006, bevelSize: .006, bevelSegments: 2, curveSegments: 10});
  bodyGeo.translate(0, 0, -T / 2);
  const faceGeo = new THREE.ShapeGeometry(rounded(W, H, R), 10);
  { // ShapeGeometry's UVs are in shape units: map them to 0..1
    const uv = faceGeo.attributes.uv; for (let i = 0; i < uv.count; i++) uv.setXY(i, uv.getX(i) / W + .5, uv.getY(i) / H + .5);
  }
  const edgeMat = new THREE.MeshStandardMaterial({color: 0x323a4c, metalness: .55, roughness: .32});
  const capMat = new THREE.MeshStandardMaterial({color: 0x161a22, metalness: .1, roughness: .6});
  const stackMat = new THREE.MeshStandardMaterial({color: 0x20263a, metalness: .4, roughness: .45});

  const art = await new Promise(res => { const i = new Image(); i.onload = () => res(i); i.onerror = () => res(null); i.src = 'assets/timefold/art/timefold-scene-operating-room.svg'; });
  const CW = 512, CH = Math.round(CW * 1.12);
  const wrap = (x, text, maxW, lines) => { const words = text.split(' '), out = []; let line = '';
    for (const w of words) { const t = line ? line + ' ' + w : w; if (x.measureText(t).width > maxW && line) { out.push(line); line = w; } else line = t; }
    out.push(line); if (out.length > lines) { out.length = lines; out[lines - 1] = out[lines - 1].replace(/\s*\S*$/, '') + '…'; } return out; };
  const rr = (x, w, h, r) => { x.beginPath(); x.roundRect(0, 0, w, h, r); };
  function front(d, i) {
    const [cat, ttl, sub, k] = SLIDES[i % SLIDES.length], col = DECK[k];
    const c = document.createElement('canvas'); c.width = CW; c.height = CH; const x = c.getContext('2d');
    rr(x, CW, CH, CW * R / W); x.clip();
    x.fillStyle = '#171a21'; x.fillRect(0, 0, CW, CH);
    // the deck's colour washing down from the top, the way the app tints a card with no picture
    let g = x.createLinearGradient(0, 0, CW * .3, CH * .62); g.addColorStop(0, col + 'cc'); g.addColorStop(.55, col + '55'); g.addColorStop(1, col + '00');
    x.fillStyle = g; x.fillRect(0, 0, CW, CH * .7);
    g = x.createRadialGradient(CW * .85, 0, 0, CW * .85, 0, CW * .9); g.addColorStop(0, '#ffffff22'); g.addColorStop(1, '#ffffff00'); x.fillStyle = g; x.fillRect(0, 0, CW, CH);
    if (art && i % 3 === 1) { x.save(); x.globalCompositeOperation = 'screen'; x.globalAlpha = .45; const s = 900 + (i * 137) % 500; x.drawImage(art, (i * 311) % (2048 - s), (i * 173) % (2048 - s), s, s * .62, 0, 0, CW, CH * .62); x.restore(); }
    g = x.createLinearGradient(0, CH * .38, 0, CH * .62); g.addColorStop(0, '#171a2100'); g.addColorStop(1, '#171a21'); x.fillStyle = g; x.fillRect(0, CH * .38, CW, CH * .3);
    x.fillStyle = '#fff'; x.font = '500 34px FK'; x.fillText(String(d[2]), 34, 62);
    x.fillStyle = col; x.font = '600 19px FK'; x.letterSpacing = '1.5px'; x.fillText(cat, 34, CH * .62); x.letterSpacing = '0px';
    x.fillStyle = '#f2f5fa'; x.font = '500 33px FK';
    wrap(x, ttl, CW - 68, 3).forEach((l, j) => x.fillText(l, 34, CH * .62 + 46 + j * 39));
    x.fillStyle = '#8b95a5'; x.font = '400 18px FK';
    wrap(x, sub, CW - 68, 2).forEach((l, j) => x.fillText(l, 34, CH * .62 + 176 + j * 24));
    return tex(c);
  }
  function back(d, i) {
    const c = document.createElement('canvas'); c.width = CW; c.height = CH; const x = c.getContext('2d');
    rr(x, CW, CH, CW * R / W); x.clip();
    const col = DECK[SLIDES[i % SLIDES.length][3]];
    let g = x.createLinearGradient(0, 0, 0, CH); g.addColorStop(0, '#2a2f45'); g.addColorStop(1, '#171a24'); x.fillStyle = g; x.fillRect(0, 0, CW, CH);
    g = x.createRadialGradient(CW * .9, 0, 0, CW * .9, 0, CW); g.addColorStop(0, '#9b87ff33'); g.addColorStop(1, '#9b87ff00'); x.fillStyle = g; x.fillRect(0, 0, CW, CH);
    const bubble = (bx, by, s, stroke) => { x.beginPath(); x.roundRect(bx, by, s * 1.3, s, s * .28); x.moveTo(bx + s * .3, by + s); x.lineTo(bx + s * .2, by + s * 1.35); x.lineTo(bx + s * .62, by + s);
      if (stroke) { x.strokeStyle = stroke; x.lineWidth = 3; x.stroke(); } else { x.fillStyle = '#9B87FF'; x.fill(); } };
    if (!d[3]) { bubble(CW / 2 - 30, CH / 2 - 52, 46, '#8a93a8'); x.fillStyle = '#8a93a8'; x.font = '500 22px FK'; x.textAlign = 'center'; x.fillText('No questions', CW / 2, CH / 2 + 40); return tex(c); }
    const [time, q] = QUESTIONS[i % QUESTIONS.length];
    bubble(34, 40, 22); x.fillStyle = '#c8bfff'; x.font = '500 20px FK'; x.fillText(time, 72, 60);
    if (d[3] > 1) { x.fillStyle = '#9B87FF'; x.font = '600 20px FK'; x.textAlign = 'right'; x.fillText('+' + (d[3] - 1), CW - 34, 60); x.textAlign = 'left'; }
    x.fillStyle = '#f2f5fa'; x.font = '500 37px FK';
    wrap(x, q, CW - 68, 6).forEach((l, j) => x.fillText(l, 34, 128 + j * 46));
    for (let j = 0; j < 3; j++) { x.fillStyle = DECK[(SLIDES[(i + j) % SLIDES.length][3])] + 'aa'; x.beginPath(); x.roundRect(34 + j * 74, CH - 64, 62, 22, 7); x.fill(); }
    return tex(c);
  }
  function tex(c) { const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace; t.anisotropy = renderer.capabilities.getMaxAnisotropy(); return t; }

  const cascade = new THREE.Group(); scene.add(cascade);
  const cards = DAYS.map((d, i) => {
    const turn = new THREE.Group(), card = new THREE.Group(); card.add(turn);
    const body = new THREE.Mesh(bodyGeo, [capMat, edgeMat]); body.castShadow = true; turn.add(body);
    // a bound stack: the day's other slides as plates behind the top card, more of them on a busier day
    const plates = Math.min(3, Math.ceil(d[2] / 14));
    for (let j = 1; j <= plates; j++) { const p = new THREE.Mesh(bodyGeo, stackMat); p.position.set(.012 * j, -.028 * j, -(T + .012) * j); p.scale.setScalar(1 - .012 * j); p.castShadow = true; turn.add(p); }
    const fm = new THREE.MeshStandardMaterial({map: front(d, i), roughness: .5, metalness: 0, transparent: true});
    const bm = new THREE.MeshStandardMaterial({map: back(d, i), roughness: .5, metalness: 0, transparent: true});
    const f = new THREE.Mesh(faceGeo, fm); f.position.z = T / 2 + .007; turn.add(f);
    const b = new THREE.Mesh(faceGeo, bm); b.rotation.y = Math.PI; b.position.z = -T / 2 - .007 - (T + .012) * plates; turn.add(b);
    cascade.add(card);
    return {card, turn, mats: [fm, bm, capMat], d, casters: turn.children.filter(m => m.castShadow)};
  });

  // labels beside the cards, drawn in HTML so they stay sharp
  const labs = DAYS.map(d => { const e = document.createElement('div'); e.className = 'lab'; e.innerHTML = `<b>${d[0]}.${d[1]}</b><small></small>`; labelsBox.append(e); return e; });

  let f = -1.2, fv = 0, mx = 0, my = 0, cmx = 0, cmy = 0, last = performance.now(), visible = true, sizeKey = '';
  addEventListener('pointermove', ev => { mx = ev.clientX / innerWidth - .5; my = ev.clientY / innerHeight - .5; }, {passive: true});
  new IntersectionObserver(([e]) => { visible = e.isIntersecting; if (visible) requestAnimationFrame(frame); }).observe(hero);
  const v = new THREE.Vector3();
  let shownMonth = 0, shownSide = -1;

  function frame(now) {
    if (!visible) return;
    const dt = Math.min(.05, (now - last) / 1000); last = now;
    const w = stage.clientWidth, h = stage.clientHeight, narrow = w < 900;
    if (sizeKey !== w + 'x' + h) { sizeKey = w + 'x' + h; renderer.setSize(w, h, false); camera.aspect = w / h; camera.updateProjectionMatrix(); }
    const p = reduce ? .2 : progress(hero);
    const intro = smooth(.02, .14, p);
    // the wheel: a spring (k 150, near critical, as in the app) chasing the day the scroll points at
    const goal = mix(-1.2, DAYS.length - 1, smooth(.13, .95, p));
    const k = 150, c = 2 * Math.sqrt(k) * .92; fv += (k * (goal - f) - c * fv) * dt; f += fv * dt;
    // the turn: a critically damped spring (k 34), or the finger while the switch is held
    if (held) { side = mix(side, sideTarget, 1 - Math.exp(-dt * 30)); sideV = 0; }
    else { const k2 = 34, c2 = 2 * Math.sqrt(k2); sideV += (k2 * (sideTarget - side) - c2 * sideV) * dt; side += sideV * dt; }
    placeLens(clamp(side));

    // the camera: from far behind the title, in to the cascade, swaying a little with the pointer
    cmx += (mx - cmx) * .04; cmy += (my - cmy) * .04;
    camera.position.set(cmx * .7, .25 - cmy * .35, mix(narrow ? 20 : 15, narrow ? 15.5 : 9.6, intro));
    camera.lookAt(narrow ? 0 : .55, narrow ? .9 : -.2, 0);
    cascade.position.set(narrow ? 0 : mix(.6, 1.55, intro), narrow ? mix(0, 2.3, intro) : 0, mix(-3, 0, intro));

    const speed = Math.abs(fv);
    cards.forEach((o, i) => {
      const d = i - f, a = Math.abs(d);
      // newer days rise into the sky, older ones fall towards the floor, tilting back as they go (the app's cascade)
      // older days come down to rest on the floor (a soft minimum), sliding back across it into the distance
      const raw = d < 0 ? -d * 1.25 : -d * 1.22, rest = FLOOR + .62;
      const y = rest + Math.log1p(Math.exp((raw - rest) * 3)) / 3;
      o.card.position.set(.07 * d, y, -.5 * a - .35 * Math.max(0, d - 2));
      o.card.rotation.set(-(12 + 40 * Math.tanh(.8 * d)) * Math.PI / 180, -12 * Math.PI / 180, 0);
      o.card.scale.set(1, 1 + Math.min(speed * .012, .07), 1);
      // the turn ripples out from the middle day
      const s = clamp(side * (1 + .1 * 6) - .1 * Math.min(a, 6));
      o.turn.rotation.y = Math.PI * (s * s * (3 - 2 * s));
      const op = (1 - smooth(d < 0 ? 2.6 : narrow ? 1.1 : 2, d < 0 ? 4.2 : narrow ? 2.4 : 3.6, a)) * mix(.35, 1, intro);
      o.card.visible = op > .01;
      // only the days on their way down to the floor throw shadows on it; the ones up in the sky are too far above it
      for (const m of o.casters) m.castShadow = d > -.6;
      o.mats[0].opacity = o.mats[1].opacity = op;
      // labels
      const e = labs[i];
      if (a < 2.4 && intro > .5 && !narrow) {
        v.set(-W / 2 - .18, H * .12, 0).applyMatrix4(o.card.matrixWorld).project(camera);
        const sx = (v.x * .5 + .5) * w, sy = (-v.y * .5 + .5) * h;
        e.style.opacity = (1 - smooth(1.2, 2.3, a)) * smooth(.5, .8, intro);
        e.style.transform = `translate(calc(${sx}px - 100%), ${sy}px) scale(${a < .5 ? 1.25 : 1})`;
        const on = a < .5; e.classList.toggle('on', on);
        const n = side > .5 ? o.d[3] : o.d[2];
        e.querySelector('small').textContent = on ? (side > .5 ? `${n} question${n === 1 ? '' : 's'}` : `${n} slides`) + ' · ' + WD[new Date(2026, o.d[0] - 1, o.d[1]).getDay()] : String(n);
      } else e.style.opacity = 0;
    });

    // the year beside them: the month of the middle day, and its line
    const mid = DAYS[clamp(Math.round(f), 0, DAYS.length - 1)], q = side > .5 ? 1 : 0;
    if (mid[0] !== shownMonth || q !== shownSide) {
      shownMonth = mid[0]; shownSide = q;
      $('#yrMonth').textContent = MONTH[mid[0]][0];
      $('#yrLine').textContent = q ? qLine(mid[0]) : MONTH[mid[0]][2];
    }
    $('#yrOpen').textContent = `Open ${MONTH[mid[0]][1]} ${mid[1]}`;
    title.style.opacity = 1 - smooth(.02, .1, p);
    title.style.transform = `translateY(${-smooth(0, .12, p) * 60}px) scale(${1 - smooth(0, .12, p) * .06})`;
    year.style.opacity = smooth(.1, .17, p) * (1 - smooth(.97, 1, p));
    year.style.transform = (narrow ? '' : 'translateY(-50%) ') + `translateX(${(1 - smooth(.1, .18, p)) * -30}px)`;
    swWrap.classList.toggle('show', p > .15 && p < .99);

    const stars = scene.getObjectByName('stars'); stars.material.uniforms.t.value = now / 1000; stars.rotation.y = now * .000006 + cmx * .02;
    nebula.forEach((n, j) => { n.position.x += Math.sin(now * .00005 + j * 2) * .002; });
    renderer.render(scene, camera);
    if (!reduce) requestAnimationFrame(frame);
  }
  requestAnimationFrame(frame);
  if (reduce) addEventListener('resize', () => requestAnimationFrame(frame));
}
sky();

/* ------------------------------------------------------------------ 2. the statement lights up word by word */
const st = $('#statement');
st.innerHTML = st.textContent.trim().split(/\s+/).map(w => `<span class="w${/night|sky\.|flip/.test(w) ? ' acc' : ''}">${w}</span>`).join(' ');
const words = $$('.w', st);
function lightWords() {
  const r = st.getBoundingClientRect(), t = clamp((innerHeight * .78 - r.top) / (r.height + innerHeight * .35));
  const n = Math.round(t * words.length); words.forEach((w, i) => w.classList.toggle('lit', i < n));
}

/* ------------------------------------------------------------------ 3–4. the real app, scrubbed by the scroll */
const scrubs = $$('.scrub').map(sec => {
  const cv = $('canvas.seq', sec), ctx = cv.getContext('2d'), n = +sec.dataset.frames, base = sec.dataset.seq;
  const imgs = new Array(n); let loaded = false, drawn = -1;
  const load = () => { if (loaded || reduce) return; loaded = true;
    for (let i = 0; i < n; i++) { const im = new Image(); im.decoding = 'async'; im.src = base + String(i).padStart(2, '0') + '.webp'; imgs[i] = im;
      if (i === 0) im.onload = () => { cv.classList.add('ready'); drawn = -1; tick(); }; } };
  new IntersectionObserver(([e]) => { if (e.isIntersecting) load(); }, {rootMargin: '150% 0px'}).observe(sec);
  return {sec, draw() {
    const p = progress(sec); sec.classList.toggle('in', p > 0 || sec.getBoundingClientRect().top < innerHeight * .5);
    if (!loaded) return;
    // hold the first and last frames a little at each end, so the motion reads
    let i = Math.round(smooth(.12, .88, p) * (n - 1));
    while (i > 0 && !(imgs[i]?.complete && imgs[i].naturalWidth)) i--;
    if (i !== drawn && imgs[i]?.complete && imgs[i].naturalWidth) { ctx.drawImage(imgs[i], 0, 0, cv.width, cv.height); drawn = i; }
  }};
});

/* ------------------------------------------------------------------ 5. the book: pages turn round the spine */
(() => {
  const pages = $('#pages'), top = $('#pageTop'), under = $('#pageUnder'), pill = $('.pill');
  const SRC = {nov: 'assets/timefold/book-nov.webp', dec: 'assets/timefold/book-dec.webp'}, ORDER = ['nov', 'dec'];
  const ALT = {nov: 'Timefold’s calendar on iPhone Duo: November 2026, 24 study days, 614 slides', dec: 'Timefold’s calendar on iPhone Duo: December 2026, seven study days, 121 slides'};
  let cur = 'dec', busy = false;
  const pad = () => parseFloat(getComputedStyle(top).top) || 0;
  function turn(to) {
    if (busy || to === cur) return; busy = true;
    const forward = ORDER.indexOf(to) > ORDER.indexOf(cur), from = SRC[cur], next = SRC[to];
    for (const b of $$('button', pill)) b.setAttribute('aria-pressed', String(b.dataset.m === to));
    if (reduce) { top.src = next; top.alt = ALT[to]; cur = to; busy = false; return; }
    under.src = next;
    const p = pad(), r = getComputedStyle(top).borderRadius;
    const half = (src, right, cls) => { const e = document.createElement('div'); e.className = cls;
      Object.assign(e.style, {backgroundImage: `url(${src})`, backgroundPosition: right ? 'right center' : 'left center', left: right ? '50%' : p + 'px',
        borderRadius: right ? `0 ${r} ${r} 0` : `${r} 0 0 ${r}`}); return e; };
    // forward: the right half lifts and falls to the left; back in time: the left half turns over to the right
    const keep = half(from, !forward, 'cover-half');
    const leaf = document.createElement('div'); leaf.className = 'leaf';
    Object.assign(leaf.style, {left: forward ? '50%' : p + 'px', transformOrigin: forward ? 'left center' : 'right center'});
    const fr = half(from, forward, 'face front'), bk = half(next, !forward, 'face back');
    for (const e of [fr, bk]) { e.style.left = 0; e.style.inset = 0; const s = document.createElement('i'); s.style.cssText = 'position:absolute;inset:0;border-radius:inherit;pointer-events:none'; e.append(s); }
    leaf.append(fr, bk); pages.append(keep, leaf); top.style.visibility = 'hidden';
    const dir = forward ? -1 : 1, ms = 1150, ease = 'cubic-bezier(.45,.05,.2,1)';
    leaf.animate([{transform: 'rotateY(0deg)'}, {transform: `rotateY(${dir * 90}deg) translateZ(30px)`, offset: .5}, {transform: `rotateY(${dir * 180}deg)`}], {duration: ms, easing: ease, fill: 'forwards'});
    // the page darkens as it turns away from the light, and the page below sits in its shadow until it lands
    fr.lastChild.animate([{background: '#000', opacity: 0}, {background: '#000', opacity: .55}], {duration: ms / 2, easing: ease, fill: 'forwards'});
    bk.lastChild.animate([{background: '#000', opacity: .55}, {background: '#000', opacity: 0}], {duration: ms / 2, delay: ms / 2, easing: ease, fill: 'forwards'});
    const sh = document.createElement('i'); sh.style.cssText = `position:absolute;top:${p}px;bottom:${p}px;${forward ? 'left:50%' : 'right:50%'};width:calc(50% - ${p}px);background:linear-gradient(${forward ? 90 : 270}deg,#0009,#0000 70%);pointer-events:none;z-index:1`;
    pages.append(sh); sh.animate([{opacity: 0}, {opacity: 1, offset: .3}, {opacity: 0}], {duration: ms, easing: ease, fill: 'forwards'});
    setTimeout(() => { top.src = next; top.alt = ALT[to]; top.style.visibility = ''; keep.remove(); leaf.remove(); sh.remove(); cur = to; busy = false; }, ms + 20);
  }
  pill.addEventListener('click', ev => { const b = ev.target.closest('button.has'); if (b) turn(b.dataset.m); });
  // the book turns back a month on its own the first time it comes into view
  new IntersectionObserver(([e], o) => { if (e.intersectionRatio > .6) { o.disconnect(); setTimeout(() => turn('nov'), 600); setTimeout(() => turn('dec'), 2600); } }, {threshold: .6}).observe(pages);
})();

/* ------------------------------------------------------------------ reveals */
const io = new IntersectionObserver(es => es.forEach(e => { if (e.isIntersecting) { e.target.classList.add('in'); io.unobserve(e.target); } }), {threshold: .2});
$$('.tile').forEach((t, i) => { t.style.transitionDelay = (i % 3) * 90 + 'ms'; io.observe(t); });

let ticking = false;
function tick() { ticking = false; lightWords(); scrubs.forEach(s => s.draw()); }
addEventListener('scroll', () => { if (!ticking) { ticking = true; requestAnimationFrame(tick); } }, {passive: true});
addEventListener('resize', tick); tick();
