/* Buildless, dependency-free documentation UI. */
(() => {
  'use strict';
  document.documentElement.classList.add('js');
  const $ = id => document.getElementById(id);
  const all = selector => [...document.querySelectorAll(selector)];
  const say = message => { $('status-message').textContent = message; };
  const normalize = value => value.toLocaleLowerCase('de').normalize('NFD').replace(/[\u0300-\u036f]/g,'').replace(/ß/g,'ss');
  const hashID = () => {try{return decodeURIComponent(location.hash.slice(1)||'start');}catch{return 'start';}};
  let themes = ['system','light','dark'], theme = 'system';
  try { theme = localStorage.getItem('modal-body-theme') || 'system'; } catch {}
  if (!themes.includes(theme)) theme='system';
  function applyTheme() {
    if (theme === 'system') delete document.documentElement.dataset.theme;
    else document.documentElement.dataset.theme = theme;
    $('theme-label').textContent = {system:'System',light:'Hell',dark:'Dunkel'}[theme];
    $('theme-toggle').setAttribute('aria-label','Farbschema: '+$('theme-label').textContent+'. Zum nächsten Schema wechseln.');
  }
  applyTheme();
  $('theme-toggle').addEventListener('click',()=>{
    theme=themes[(themes.indexOf(theme)+1)%themes.length];
    try { localStorage.setItem('modal-body-theme',theme); } catch {}
    applyTheme();
  });
  const menu = open => {
    $('sidebar').classList.toggle('open',open);document.body.classList.toggle('menu-open',open);
    $('menu-toggle').setAttribute('aria-expanded',String(open));
    $('menu-toggle').setAttribute('aria-label',open?'Navigation schließen':'Navigation öffnen');
    drawerAccess();
    if (open) $('sidebar').querySelector('a').focus();
  };
  $('menu-toggle').addEventListener('click',()=>menu(!$('sidebar').classList.contains('open')));
  document.addEventListener('keydown',event=>{
    if(event.key==='Escape'){menu(false);$('search').value='';search();}
    if(event.key==='/'&&!['INPUT','TEXTAREA','SELECT'].includes(document.activeElement.tagName)){
      event.preventDefault();$('search').focus();
    }
  });
  // Keep the mobile drawer out of the keyboard focus order when closed.
  const mobile = matchMedia('(max-width:760px)');
  function drawerAccess(){ $('sidebar').inert=mobile.matches&&!$('sidebar').classList.contains('open'); }
  new MutationObserver(drawerAccess).observe($('sidebar'),{attributes:true,attributeFilter:['class']});
  mobile.addEventListener('change',()=>{menu(false);drawerAccess();});drawerAccess();
  const views=all('[data-view]');
  function route(initial=false){
    const id=hashID();
    const target=$(id);const section=target?.closest('[data-view]')||$('start');
    const selected=target?.classList.contains('instrument-detail')?target:null;
    for(const view of views)view.hidden=view!==section;
    all('.instrument-detail').forEach(article=>article.classList.toggle('selected',article===selected));
    document.querySelector('[data-atlas-overview]').hidden=!!selected;
    all('[data-nav]').forEach(a=>{if(a.dataset.nav===section.id)a.setAttribute('aria-current','page');else a.removeAttribute('aria-current');});
    if(!initial)menu(false);
    document.title=(target?.dataset.title||section.querySelector('h2')?.textContent||'Handbuch')+' · Modal Body '+MODAL_BODY.dspVersion;
    // Stop samples when changing views; no background audio behind another page.
    all('audio').forEach(audio=>{if(audio.closest('[data-view]')!==section||selected&&!selected.contains(audio))audio.pause();});
    if(!initial){
      const destination=target&&target!==section?target:section;
      destination.scrollIntoView({block:'start',behavior:'instant'});
      const heading=destination.querySelector('h2,h3');
      if(heading){heading.tabIndex=-1;heading.focus({preventScroll:true});}
    }
  }
  // Build once from the entire document, including all currently hidden views.
  const index=all('[data-search]').map(node=>({id:node.id,title:node.dataset.title,text:node.textContent.replace(/\s+/g,' ').trim()})).map(entry=>({...entry,normalized:normalize(entry.title+' '+entry.text)}));
  function marked(text,words){
    const span=document.createElement('span');
    // Highlight without inserting the query into HTML or a regular expression.
    const norm=normalize(text);const ranges=[];
    for(const word of words){let at=norm.indexOf(word);if(at>=0)ranges.push([at,at+word.length]);}
    ranges.sort((a,b)=>a[0]-b[0]);let offset=0;
    for(const [start,end]of ranges){if(start<offset)continue;span.append(document.createTextNode(text.slice(offset,start)));const mark=document.createElement('mark');mark.textContent=text.slice(start,end);span.append(mark);offset=end;}
    span.append(document.createTextNode(text.slice(offset)));return span;
  }
  function search(){
    const words=normalize($('search').value.trim()).split(/\s+/).filter(Boolean);
    $('search-results').hidden=!words.length;$('search-list').replaceChildren();
    if(!words.length)return;
    const hits=index.filter(entry=>words.every(word=>entry.normalized.includes(word))).sort((a,b)=>Number(words.every(w=>normalize(b.title).includes(w)))-Number(words.every(w=>normalize(a.title).includes(w))));
    $('search-count').textContent=hits.length?`${hits.length} Treffer im gesamten Handbuch`:'Keine Treffer. Versuche einen Klangkörper, Parameternamen oder eine Strudel-Methode.';
    for(const entry of hits){
      const li=document.createElement('li'),link=document.createElement('a'),p=document.createElement('p');
      link.href='#'+entry.id;link.append(marked(entry.title,words));
      const start=Math.max(0,normalize(entry.text).indexOf(words[0])-65);
      p.append(marked((start?'… ':'')+entry.text.slice(start,start+210)+' …',words));
      link.addEventListener('click',()=>{$('search').value='';search();if(location.hash==='#'+entry.id)route();});
      li.append(link,p);$('search-list').append(li);
    }
  }
  $('search').addEventListener('input',search);
  function filterAtlas(){
    let count=0;all('.instrument-card').forEach(card=>{card.hidden=!!$('atlas-filter').value&&card.dataset.category!==$('atlas-filter').value;if(!card.hidden)count++;});
    $('atlas-count').textContent=count+' Klangkörper';
  }
  $('atlas-filter').addEventListener('change',filterAtlas);
  $('parameter-filter').addEventListener('change',()=>all('.parameter-card').forEach(card=>card.hidden=!!$('parameter-filter').value&&!card.dataset.title.startsWith($('parameter-filter').value+'/')));
  // Deep links from search also reveal entries hidden by a previous filter.
  addEventListener('hashchange',()=>{
    const target=$(hashID());
    if(target?.classList.contains('parameter-card')){target.hidden=false;$('parameter-filter').value='';all('.parameter-card').forEach(c=>c.hidden=false);}
    route();
  });
  all('.copy').forEach(button=>button.addEventListener('click',async()=>{
    const text=button.parentElement.querySelector('code').textContent;
    try{
      if(navigator.clipboard?.writeText)await navigator.clipboard.writeText(text);
      else{
        const area=document.createElement('textarea');area.value=text;area.style.position='fixed';area.style.opacity='0';document.body.append(area);area.select();area.setSelectionRange(0,text.length);
        const copied=document.execCommand('copy');area.remove();if(!copied)throw Error('clipboard');
      }
      button.textContent='Kopiert';say('Strudel-Beispiel kopiert.');setTimeout(()=>button.textContent='Kopieren',1800);
    }catch{say('Automatisches Kopieren ist hier nicht erlaubt. Den Code markieren und über das Browsermenü kopieren.');}
  }));
  all('audio').forEach(audio=>audio.addEventListener('play',()=>all('audio').forEach(other=>{if(other!==audio)other.pause();})));
  const line=(x1,y1,x2,y2,cls)=>`<line x1="${x1}" y1="${y1}" x2="${x2}" y2="${y2}" class="${cls}"/>`;
  const label=(x,y,text)=>`<text x="${x}" y="${y}">${text}</text>`;
  function spectrum(){
    const body=MODAL_BODY.atlas[Number($('lab-body').value)],h=Number($('lab-harmonicity').value);
    const values=body.ratios.map(r=>r+h*(Math.max(1,Math.floor(r+.5))-r));
    const max=Math.ceil(Math.max(...body.ratios,...values)*1.08),x=r=>55+Math.log2(r)/Math.log2(max)*655;
    let svg=line(55,220,720,220,'grid');
    for(let r=1;r<=max;r*=2)svg+=line(x(r),35,x(r),220,'grid')+label(x(r)-6,245,r+'×');
    body.ratios.forEach((r,i)=>svg+=line(x(r),95,x(r),218,'base-line')+line(x(values[i]),55+(i%2)*18,x(values[i]),218,'mode-line')+label(x(values[i])-4,40+(i%2)*18,i+1));
    $('spectrum').innerHTML=svg;$('harmonicity-value').value=h.toLocaleString('de');
    $('spectrum-description').textContent=`${body.name}: Harmonicity ${h.toLocaleString('de')}. Gestrichelt: Materialverhältnisse. Orange: umgestimmte Moden. Logarithmische Frequenzachse, ohne Pegel- oder Dämpfungsdarstellung. Bei Saiten zeigt dieses Diagramm die Grundtabelle vor Steifigkeit.`;
    $('spectrum-table').querySelector('tbody').innerHTML=values.map((v,i)=>`<tr><td>${i+1}</td><td>${body.ratios[i].toFixed(4)}</td><td>${v.toFixed(4)}</td></tr>`).join('');
  }
  function decay(){
    const tau=Number($('lab-decay-control').value),freq=Number($('lab-frequency').value);
    const path=(fn)=>Array.from({length:701},(_,i)=>`${i?'L':'M'}${45+i*.96},${125-90*fn(i/700*3)}`).join(' ');
    $('decay-chart').innerHTML=line(45,125,720,125,'grid')+line(45,25,45,225,'grid')+`<path class="curve" d="${path(t=>Math.exp(-t/tau)*Math.sin(2*Math.PI*freq*t))}"/><path class="envelope" d="${path(t=>Math.exp(-t/tau))}"/><path class="envelope" d="${path(t=>-Math.exp(-t/tau))}"/>`+label(45,250,'0 s')+label(270,250,'1 s')+label(495,250,'2 s')+label(680,250,'3 s')+label(10,38,'+1')+label(10,220,'−1');
    $('decay-value').value=tau.toLocaleString('de')+' s';$('frequency-value').value=freq+' Hz';
    $('decay-description').textContent=`y(t) = exp(−t/τ) sin(2πft). τ = ${tau.toLocaleString('de')} s; T₆₀ ≈ ${(tau*Math.log(1000)).toLocaleString('de',{maximumFractionDigits:2})} s. Die niedrige Darstellungsfrequenz macht die einzelnen Schwingungen sichtbar; sie ist keine Audioausgabe.`;
  }
  function bessel0(x){let sum=1,term=1;for(let k=1;k<24;k++){term*=-(x*x)/(4*k*k);sum+=term;}return sum;}
  function membrane(){
    const pos=Number($('lab-position').value),amp=bessel0(2.4048255577*pos);
    const points=Array.from({length:201},(_,i)=>`${i?'L':'M'}${65+i*3.2},${210-155*bessel0(2.4048255577*i/200)}`).join(' ');
    $('membrane-chart').innerHTML=line(65,210,710,210,'grid')+line(65,40,65,210,'grid')+`<path class="curve" d="${points}"/>`+line(65+pos*640,40,65+pos*640,210,'base-line')+`<circle cx="${65+pos*640}" cy="${210-155*amp}" r="7"/>`+label(65,245,'Zentrum · 0')+label(615,245,'Rand · 1')+label(15,60,'1')+label(15,215,'0');
    $('position-value').value=pos.toLocaleString('de');$('membrane-description').textContent=`Normierte Grundmode J₀(2,4048 · r/R). Position ${pos.toLocaleString('de')}: relatives Anregungsgewicht ${amp.toLocaleString('de',{maximumFractionDigits:3})}. Der festgehaltene Rand ist ein Knoten dieser idealen Mode; höhere Moden haben weitere Knoten.`;
  }
  ['lab-body','lab-harmonicity'].forEach(id=>$(id).addEventListener('input',spectrum));
  ['lab-decay-control','lab-frequency'].forEach(id=>$(id).addEventListener('input',decay));
  $('lab-position').addEventListener('input',membrane);spectrum();decay();membrane();route(true);

  let registration,waiting,accepted=false,activeUpdate=false;
  const release = document.querySelector('meta[name="modal-release"]').content;
  const pin = worker => worker?.postMessage({type:'PIN_RELEASE',revision:release});
  function offer(worker){waiting=worker;activeUpdate=!worker;$('update-banner').hidden=false;}
  $('dismiss-update').addEventListener('click',()=>$('update-banner').hidden=true);
  $('apply-update').addEventListener('click',()=>{
    if(activeUpdate){location.reload();return;}
    if(waiting){accepted=true;$('apply-update').disabled=true;waiting.postMessage({type:'ACTIVATE_UPDATE'});}
  });
  async function checkUpdates(explicit=false){
    if(!registration){if(explicit)say('Offline-Installation ist in diesem Browserkontext nicht verfügbar. HTTPS oder localhost verwenden.');return;}
    try{await registration.update();if(registration.waiting)offer(registration.waiting);else if(explicit)say('Update-Prüfung abgeschlossen. Eine neue Fassung wird gegebenenfalls noch heruntergeladen.');}
    catch{if(explicit)say('Update-Prüfung ohne Verbindung nicht möglich. Die gespeicherte Ausgabe bleibt verfügbar.');}
  }
  $('check-update').addEventListener('click',()=>checkUpdates(true));
  let lastCheck=Date.now();document.addEventListener('visibilitychange',()=>{if(!document.hidden&&Date.now()-lastCheck>60000){lastCheck=Date.now();checkUpdates();}});
  function askVersion(worker){return new Promise(resolve=>{if(!worker){resolve(null);return;}const channel=new MessageChannel();const timer=setTimeout(()=>resolve(null),2000);channel.port1.onmessage=event=>{clearTimeout(timer);resolve(event.data);};worker.postMessage({type:'VERSION'},[channel.port2]);});}
  if('serviceWorker'in navigator&&location.protocol!=='file:'){
    navigator.serviceWorker.addEventListener('controllerchange',()=>{pin(navigator.serviceWorker.controller);if(accepted)location.reload();});
    navigator.serviceWorker.addEventListener('message',event=>{
      if(event.data?.type==='RELEASE_ACTIVE'){
        if(accepted){location.reload();return;}
        if(navigator.serviceWorker.controller)offer(null);
      }
    });
    navigator.serviceWorker.register('./sw.js',{scope:'./',updateViaCache:'none'}).then(async reg=>{
      registration=reg;
      const current=navigator.serviceWorker.controller;
      pin(current);
      if(reg.waiting)offer(reg.waiting);
      reg.addEventListener('updatefound',()=>{
        const installing=reg.installing;$('offline-state').textContent=current?'Neue Ausgabe wird gespeichert …':'Offline-Ausgabe wird gespeichert …';
        installing?.addEventListener('statechange',()=>{
          if(installing.state==='installed'){
            $('offline-state').textContent='Offline bereit';
            if(current)offer(reg.waiting||installing);
          }
          if(installing.state==='redundant')$('offline-state').textContent='Offline-Speichern fehlgeschlagen; online erneut versuchen';
        });
      });
      const ready=await navigator.serviceWorker.ready;
      $('offline-state').textContent='Offline bereit';
      const [oldVersion,newVersion]=await Promise.all([askVersion(current),askVersion(ready.active)]);
      if(current&&oldVersion&&newVersion&&oldVersion.revision!==newVersion.revision)offer(null);
      if(current===ready.active&&release===newVersion?.revision)current.postMessage({type:'CLEAN_UNUSED'});
      checkUpdates();
    }).catch(()=>{$('offline-state').textContent='Offline-Speicher nicht verfügbar';});
  }else $('offline-state').textContent='Offline-Installation benötigt HTTPS und Service Worker';
  addEventListener('offline',()=>say('Du bist offline. Gespeicherte Dokumentation und Hörproben bleiben nutzbar.'));
  addEventListener('online',()=>{say('Verbindung wiederhergestellt.');checkUpdates();});
  let installPrompt;
  addEventListener('beforeinstallprompt',event=>{event.preventDefault();installPrompt=event;$('install-app').hidden=false;});
  $('install-app').addEventListener('click',async()=>{if(installPrompt){await installPrompt.prompt();installPrompt=null;$('install-app').hidden=true;}});
})();
