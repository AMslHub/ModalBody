// Run from the repository root. Only uses a disposable browser profile.
import {chromium} from '../../build/strudel-tools/node_modules/playwright/index.mjs';
import fs from 'node:fs';
import assert from 'node:assert/strict';
const browser = await chromium.launch({headless:true,
  ignoreDefaultArgs:['--mute-audio'],args:['--no-sandbox','--autoplay-policy=no-user-gesture-required']});
const page = await browser.newPage();
const watchdog=setTimeout(()=>{console.error('Browser test exceeded 60 seconds');browser.close();},60000);
const errors=[];
page.on('pageerror',error=>errors.push(error.message));
page.on('console',message=>{console.log('BROWSER',message.type(),message.text().slice(0,350));if(message.type()==='error')errors.push(message.text())});
page.on('requestfailed',request=>console.log('REQUEST FAILED',request.url(),request.failure()?.errorText));
try {
  // Test at the requested rate regardless of the host's default audio device.
  await page.addInitScript(()=>{
    const Original=window.AudioContext;
    window.AudioContext=class extends Original {
      constructor(options={}) { super({...options,sampleRate:48000}); }
    };
  });
  await page.goto('https://warm.strudel.cc/',{waitUntil:'domcontentloaded',timeout:60000});
  console.log('Warm loaded');
  await page.waitForFunction(()=>globalThis.strudelMirror?.repl && typeof registerSound==='function');
  const prebake=fs.readFileSync('out/strudel-v2.9.1/Modal-Body-Prebake-v2.9.1.txt','utf8');
  // The same store operation as Warm's Prebake Save control, in this disposable profile.
  await page.evaluate(async text=>{
    const {g:settings}=await import('/_astro/MiniRepl.kdXqMmer.js');
    settings.setKey('prebakeScript',text);
  },prebake);
  await page.reload({waitUntil:'domcontentloaded'});
  await page.waitForFunction(()=>globalThis.strudelMirror?.repl);
  console.log('Saved settings',await page.evaluate(async()=>{
    const {g:settings}=await import('/_astro/MiniRepl.kdXqMmer.js');
    strudelMirror.prebaked.then(()=>console.log('Automatic prebake completed'),e=>console.error('Automatic prebake failed',e));
    return {length:settings.get().prebakeScript?.length,storageKeys:Object.keys(localStorage).filter(k=>/prebake/i.test(k))};
  }));
  await page.mouse.click(12,12);
  await page.waitForFunction(()=>typeof globalThis.loadMyModalBody==='function');
  // Warm's initAudioOnFirstClick resolves only after a real mousedown.
  await page.mouse.click(12,12);
  await page.waitForFunction(()=>getAudioContext().state==='running');
  console.log('Prebake installed');
  const report={browser:await browser.version(),url:page.url(),installation:'Warm Prebake setting saved, reload, automatic execution',errors};
  report.initialize=await page.evaluate(async()=>{
    const connect=globalThis.connectToDestination;
    globalThis.mbConnections=0;
    globalThis.connectToDestination=(...args)=>{mbConnections++;return connect(...args)};
    const body=await loadMyModalBody({instances:2});
    globalThis.mbNodes=body.instanceIds.map(id=>body.getInstance(id).node);
    globalThis.mbAnalysers=body.instanceIds.map(id=>{
      const a=body.context.createAnalyser();a.fftSize=2048;body.getInstance(id).output.connect(a);return a;
    });
    return {sourceSHA256:body.schema.sourceSHA256,integrationSHA256:body.schema.integrationSHA256,
      rate:body.context.sampleRate,connections:mbConnections};
  });
  assert.equal(report.initialize.rate,48000);assert.equal(report.initialize.connections,2);
  const pattern=id=>'await globalThis.loadMyModalBody({instances:2})\nsetcpm(120)\n'+
    'note("c3 e3 g3 c4").s("modalbody").mbinstance('+id+').mbvolume(0.2)';
  const evaluate=code=>page.evaluate(async code=>{
    strudelMirror.setCode(code);await strudelMirror.evaluate();
    if(strudelMirror.repl.state.evalError)throw strudelMirror.repl.state.evalError;
  },code);
  const attach=()=>page.evaluate(()=>{
    const a=getAudioContext().createAnalyser();a.fftSize=2048;
    getSuperdoughAudioController().output.destinationGain.connect(a);globalThis.mbMasterAnalyser=a;
  });
  const read=()=>page.evaluate(async()=>{
    const rms=a=>{const x=new Float32Array(a.fftSize);a.getFloatTimeDomainData(x);return Math.sqrt(x.reduce((s,v)=>s+v*v,0)/x.length)};
    return {bodyRms:mbAnalysers.map(rms),masterRms:rms(mbMasterAnalyser),registered:!!getSound('modalbody'),
      statuses:await modalBody.statusAll(),sameNodes:mbNodes.every((n,id)=>n===modalBody.getInstance(id).node),
      connections:mbConnections,error:strudelMirror.repl.state.schedulerError?.message};
  });
  const check=(result,id)=>{
    assert(result.registered);assert(result.sameNodes);assert(!result.error,result.error);
    assert(result.bodyRms[id]>1e-5);assert(result.masterRms>1e-5,'No audio at the current Strudel master');
    for(const s of Object.values(result.statuses)){assert.equal(s.initializations,1);assert.equal(s.nonfinite,0)}
  };
  await evaluate(pattern(0));await attach();await page.waitForTimeout(1200);
  report.before=await read();check(report.before,0);
  // Master-only reset while running: the next hit reconnects without a loader call.
  await page.evaluate(()=>resetGlobalEffects());await attach();await page.waitForTimeout(1200);
  report.nextEventRecovery=await read();check(report.nextEventRecovery,0);
  assert.equal(report.nextEventRecovery.connections,3);
  await page.evaluate(()=>loadMyModalBody({instances:2}));
  assert.equal(await page.evaluate(()=>mbConnections),4); // Also reconnect the idle body.
  report.roundTrips=[];
  for(let round=0;round<3;round++){
    // Same reset functions used by Warm's project switch handler. Other project
    // uses a built-in synth; the return project explicitly calls our loader.
    const reset=()=>page.evaluate(async()=>{
      strudelMirror.repl.stop();resetDefaultValues();resetGlobalEffects();resetLoadedSounds();
      const {E:loadBuiltins}=await import('/_astro/MiniRepl.kdXqMmer.js');await loadBuiltins();
      return {modalRegistered:!!getSound('modalbody'),sineRegistered:!!getSound('sine')};
    });
    const awayReset=await reset();assert(!awayReset.modalRegistered);assert(awayReset.sineRegistered);
    await evaluate('setcpm(120)\ns("sine*4").gain(0.1)');await attach();await page.waitForTimeout(700);
    const away=await read();assert(away.masterRms>1e-5);
    const backReset=await reset();assert(!backReset.modalRegistered);
    const id=round%2;
    await evaluate(pattern(id));
    await page.evaluate(other=>modalBody.getInstance(other).stop(),1-id);
    await attach();await page.waitForTimeout(1200);
    const back=await read();check(back,id);
    assert(back.bodyRms[1-id]<1e-6,'Unselected body must be muted for attribution');
    const old=report.roundTrips.at(-1)?.back??report.nextEventRecovery;
    assert(back.statuses[id].events>old.statuses[id].events);
    // Scheduler resume reconnects both bodies on the away and return projects.
    assert.equal(back.connections,8+4*round);
    report.roundTrips.push({awayReset,away,backReset,back});
  }
  await page.evaluate(async()=>{
    await Promise.all(Array.from({length:6},()=>loadMyModalBody({instances:2})));
  });
  await page.waitForTimeout(600);report.repeatedLoad=await read();check(report.repeatedLoad,0);
  assert.equal(report.repeatedLoad.connections,16,'Repeated loading duplicated master connections');
  assert.equal(errors.length,0,errors.join('\n'));
  await page.evaluate(()=>strudelMirror.repl.stop());
  fs.writeFileSync('build/strudel/project-switch-validation.json',JSON.stringify(report,null,2)+'\n');
  console.log('PROJECT SWITCH PASSED',JSON.stringify({browser:report.browser,roundTrips:report.roundTrips.length,masterRms:report.roundTrips.map(r=>r.back.masterRms),connections:report.repeatedLoad.connections,errors}));
} finally {clearTimeout(watchdog);await browser.close()}
