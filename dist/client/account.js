(() => {
  const byId = id => document.getElementById(id);
  const pages = byId('account-pages');
  const picker = byId('get-started');
  const auth = byId('sign-in');
  const profile = byId('profile');
  const legal = [byId('terms'),byId('privacy')];
  const save = byId('save-plan');
  const choices = [...picker.querySelectorAll('input')];
  const hosted = document.body.hasAttribute('data-hosted');
  const storageKey = 'archeus-profile';
  const currency = new Intl.NumberFormat('en-US',{style:'currency',currency:'USD'});
  const money = cents => currency.format(cents / 100);
  let user, loginOrb, toastTimer;
  let record = {apps:[], name:'', revision:0};
  let pending = false;
  let editing = false;
  let busy = false;
  let ready = false;
  let active = false;

  function status(text='',retry) {
    const box = byId('account-status');
    clearTimeout(toastTimer);
    box.hidden = !text;
    box.querySelector('span').textContent = text;
    byId('retry-account').hidden = !retry;
    byId('retry-account').onclick = retry || null;
    if (text && !retry) toastTimer = setTimeout(()=>box.hidden=true,6500);
  }

  // Stage plans come from the pricing cards, so prices live in one place.
  const plans = [...document.querySelectorAll('.plan[data-plan]')].map(card=>({
    name:card.dataset.name, apps:card.dataset.apps.split(' '), price:Number(card.dataset.price)
  }));
  const appName = key => byId(key)?.dataset.name || key;

  // The cheapest way to cover the chosen apps: any mix of stage plans plus single apps.
  function quote(list) {
    const chosen = new Map(list.map(item=>[item.value,Number(item.dataset.price)]));
    const subtotal = [...chosen.values()].reduce((sum,price)=>sum+price,0);
    let best = {total:subtotal, used:[], covered:new Set()};
    for (let mask=1; mask < 1<<plans.length; mask++) {
      const used = plans.filter((_,index)=>mask & 1<<index);
      if (!used.every(plan=>plan.apps.some(app=>chosen.has(app)))) continue;
      const covered = new Set(used.flatMap(plan=>plan.apps));
      const total = used.reduce((sum,plan)=>sum+plan.price,0) +
        [...chosen].filter(([app])=>!covered.has(app)).reduce((sum,[,price])=>sum+price,0);
      if (total < best.total) best = {total, used, covered};
    }
    const extras = [...best.covered].filter(app=>!chosen.has(app)).map(appName);
    return {subtotal, total:best.total, saving:subtotal-best.total, used:best.used, extras};
  }

  function drawEstimate(view,list) {
    const {subtotal, total, saving, used, extras} = quote(list);
    const count = list.length===1 ? '1 app' : list.length+' apps';
    const planLabel = used.length ? used.map(plan=>plan.name).join(' + ')+(used.length>1?' plans':' plan') : 'Stage plan savings';
    view.querySelector('.costs').innerHTML =
      '<div><span>'+count+' at single-app prices</span><span>'+money(subtotal)+'</span></div>'+
      '<div><span>'+planLabel+'</span>'+
      (saving ? '<span class="saving">−'+money(saving)+'</span>' : '<span>'+money(0)+'</span>')+'</div>'+
      (extras.length ? '<div class="extras"><span>Also included: '+extras.join(', ')+'</span></div>' : '')+
      '<div class="total"><b>'+money(total)+'</b><span>/ month</span></div>';
    return count+'  ·  '+money(total)+' / month';
  }

  const checked = () => choices.filter(choice=>choice.checked);
  const keys = () => checked().map(choice=>choice.value);
  function setPicks(apps) {
    for(const choice of choices) choice.checked = apps.includes(choice.value);
    drawPicker();
  }
  function drawPicker() {
    const selection = checked();
    byId('signin-summary').textContent = drawEstimate(picker,selection);
    byId('select-all').textContent = selection.length===choices.length ? 'Clear all' : 'Select all';
    picker.querySelector('.line-icons').replaceChildren(...selection.map(choice=>choice.parentNode.querySelector('img').cloneNode()));
    const unchanged = keys().join()===record.apps.join();
    save.disabled = busy || !ready || (!selection.length && !record.apps.length);
    save.textContent = busy ? 'Saving…' : active && unchanged && selection.length ? 'View profile' :
        (!selection.length && record.apps.length ? 'Remove saved apps' : 'Save plan');
  }
  byId('select-all').onclick = () => {
    editing = true;
    setPicks(checked().length===choices.length ? [] : choices.map(c=>c.value));
  };
  picker.onchange = () => { editing = true; drawPicker(); };
  for (const card of document.querySelectorAll('.plan[data-plan]')) {
    card.querySelector('[data-choose]').onclick = () => {
      editing = true;
      setPicks(card.dataset.apps.split(' '));
    };
  }
    byId('add-to-plan').onclick = () => {
    editing = true;
    setPicks([...keys(),byId('chosen').value]);
    byId('downloads').close();
  };

  function showProfile() {
    const fallback = user && user.name !== user.email ? user.name : '';
    const name = record.name || fallback;
    byId('display-name').textContent = name || 'Your profile';
    profile.querySelector('.avatar').textContent = name ?
      name.split(/\s+/).slice(0,2).map(word=>[...word][0]).join('').toLocaleUpperCase() : 'a';
    byId('email').textContent = user?.email || 'Saved in this browser';
    byId('sign-out').hidden = !user;
    const list = choices.filter(choice=>record.apps.includes(choice.value));
    drawEstimate(profile,list);
    byId('edit-plan').textContent = list.length ? 'Edit plan' : 'Choose apps';
    const saved = byId('saved-apps');
    saved.replaceChildren();
    if(!list.length) saved.innerHTML = '<p class="empty-plan">Choose an app to start your plan.</p>';
    for(const choice of list) {
      const app=byId(choice.value);
      const row=document.createElement('div');
      row.className='saved-row';
      const link=document.createElement('a');
      link.href='#'+app.id;
      link.append(choice.parentNode.querySelector('strong').cloneNode(true));
      const platforms=document.createElement('small');
      platforms.textContent=(app.id==='ortho'?'Mac':app.querySelector('[data-platform=ipad]')?'Mac, iPhone & iPad':'Mac & iPhone')+' · '+money(Number(choice.dataset.price))+'/mo';
      link.append(platforms);
      const download=document.createElement('button');
      download.className='text-action';
      download.textContent='Downloads';
      download.setAttribute('aria-label',app.dataset.name+' downloads');
      download.onclick=()=>app.querySelector('[data-download]').click();
      row.append(choice.parentNode.querySelector('img').cloneNode(),link,download);
      saved.append(row);
    }
  }

  function updateAccount() {
    for(const link of document.querySelectorAll('[data-profile]')) {
      link.textContent = active ? 'Profile' : hosted ? 'Sign in' : 'My profile';
      link.href = active ? '#profile' : '#sign-in';
    }
    byId('signin-summary').hidden = !pending;
    byId('login-copy').textContent = hosted ?
      'Sign in to save your plan and manage your apps across devices.' :
      'Save your plan and display name in this browser. Anyone using this browser can view your profile.';
    byId('continue-local').hidden = hosted;
    byId('continue-account').hidden = !user;
    byId('continue-account').textContent = user ? 'Continue as '+(record.name || user.name) : '';
    byId('chatgpt-login').hidden = !hosted || !ready || !!user;
    byId('chatgpt-login').href = '/signin-with-chatgpt?return_to='+encodeURIComponent(pending ? '/#get-started':'/#profile');
    byId('sign-out').href = '/signout-with-chatgpt?return_to=%2F';
    drawPicker();
    if (active) showProfile();
  }

  const originalTitle = document.title;
  function route() {
    const view = [picker,auth,profile,...legal].find(page=>'#'+page.id===location.hash);
    const wasOverview = pages.hidden;
    if (view===profile && !active && ready) {
      if (user) active=true;
      else { location.replace('#sign-in'); return; }
    }
    pages.hidden=!view;
    byId('overview').hidden=!!view;
    for (const section of [picker,auth,profile,...legal]) section.hidden = section!==view || (section===profile && !active);
    if (view===auth && !loginOrb) loginOrb=mountArcheusOrb(byId('login-orb'));
    loginOrb?.setActive(view===auth);
    if (view!==auth) pending=false;
    if (view) {
      if (!byId('skip').hidden) byId('skip').click();
      document.querySelector('video')?.pause();
      updateAccount();
      document.title = ({'get-started':'Get started','sign-in':'Welcome',profile:'Profile',terms:'Terms of Service',privacy:'Privacy Policy'})[view.id]+' · archeus';
      window.scrollTo({top:0,behavior:'instant'});
    } else {
      document.title=originalTitle;
      if(!wasOverview) (byId(location.hash.slice(1)) || byId('top')).scrollIntoView({behavior:'instant'});
    }
  }
  window.addEventListener('hashchange',route);

  function localProfile() {
    const data = JSON.parse(localStorage.getItem(storageKey));
    return data && Array.isArray(data.apps) && typeof data.name==='string' ? data : null;
  }

  async function loadAccount() {
    status();
    if (hosted) {
      try {
        const response = await fetch('/api/profile',{cache:'no-store'});
        if (!response.ok) throw Error();
        const data=await response.json();
        user=data.user;
        record=data.profile || {apps:[],name:'',revision:0};
        active=!!user && (record.revision>0 || location.hash==='#profile');
        try {
          const draft=JSON.parse(sessionStorage.getItem('archeus-draft'));
          sessionStorage.removeItem('archeus-draft');
          if (user && Array.isArray(draft) && location.hash==='#get-started') {
            editing=active=true;
            setPicks(draft);
            status('Review your choices and save them to your profile.');
          }
        } catch {}
      } catch {
        status('Couldn’t load your profile.',loadAccount);
        return;
      }
    } else {
      try {
        const data=localProfile();
        if (data) {record=data;active=true;}
      } catch {}
    }
    ready=true;
    if(!editing) setPicks(record.apps);
    updateAccount();
    if(location.hash==='#profile') route();
  }

  byId('chatgpt-login').onclick = event => {
    if(!pending) return;
    try {sessionStorage.setItem('archeus-draft',JSON.stringify(keys()));}
    catch {
      event.preventDefault();
      status('Allow browser storage to carry your choices through sign-in.');
    }
  };
  function conflict(current) {
    record=current;
    setPicks(record.apps);
    status('Your profile changed elsewhere. Review the latest version and make your edit again.');
  }
  async function persist(name,apps) {
    if (busy || !ready) return;
    const from=location.hash;
    busy=true;
    picker.inert=profile.inert=auth.inert=true;
    drawPicker();
    try {
      const next={name, apps, revision:record.revision};
      if (hosted) {
        next.email=user.email;
        const response=await fetch('/api/profile',{method:'PUT',headers:{'Content-Type':'application/json'},body:JSON.stringify(next)});
        if(response.status===401 || response.status===403) {
          location.reload();
          return;
        }
        const result=await response.json();
        if(response.status===409) return conflict(result.profile);
        if(!response.ok) throw Error();
        record=result.profile;
      } else {
        const current=localProfile();
        if(current && current.revision!==record.revision) return conflict(current);
        next.revision++;
        localStorage.setItem(storageKey,JSON.stringify(next));
        record=next;
      }
      active=true;
      editing=false;
      setPicks(record.apps);
      if(location.hash===from) location.hash='profile';
      status('Profile saved.');
    } catch {
      status(hosted?'Couldn’t save changes. Please try again.':'Allow browser storage to save this profile.');
    } finally {
      busy=false;
      picker.inert=profile.inert=auth.inert=false;
      updateAccount();
    }
  }
  save.onclick=()=>{
    if(!active) {pending=true;location.hash='sign-in';}
    else if(keys().join()===record.apps.join()) location.hash='profile';
    else persist(record.name,keys());
  };
  byId('continue-local').onclick=byId('continue-account').onclick=()=>{
    if(pending || (!active && !hosted)) persist(record.name,pending ? keys() : record.apps);
    else {active=true;location.hash='profile';}
  };
  byId('edit-plan').onclick=()=>setPicks(record.apps);
  const dialog=byId('name-form');
  byId('edit-name').onclick=()=>{
    byId('nick').value=record.name;
    dialog.showModal();
  };
  dialog.querySelector('form').onsubmit=event=>{
    event.preventDefault();
    dialog.close();
    persist(byId('nick').value.trim(),record.apps);
  };
  route();
  loadAccount();
})();
