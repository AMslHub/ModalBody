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
    await getAudioContext().resume();
    const [a,b]=await Promise.all([loadMyModalBody(),loadMyModalBody()]);
    globalThis.mbFirstNode=a.node;
    const analyser=a.context.createAnalyser();analyser.fftSize=2048;a.output.connect(analyser);
    globalThis.mbAnalyser=analyser;
    return {sameNode:a===b,rate:a.context.sampleRate,status:await a.status(),
      sourceSHA256:a.schema.sourceSHA256,integrationSHA256:a.schema.integrationSHA256};
  });
  console.log('Worklet initialized');
  console.log(await page.evaluate(()=>({evaluate:String(strudelMirror.evaluate),onStart:String(strudelMirror.onStartRepl),prebaked:!!strudelMirror.prebaked})));
  assert(report.initialize.sameNode);assert.equal(report.initialize.rate,48000);
  // Evaluate through the real Warm transpiler (double quoted mini notation).
  const pattern=`await globalThis.loadMyModalBody()
setcpm(120)
s("modalbody*8").mbparams({material:'steelplate', excitation:'particle', volume:0.12})
 .mbposition("0.2 0.7 0.4").mbdecay("<0.5 1.8>").mbchord('min7')`;
  report.pattern=await page.evaluate(async code=>{
    strudelMirror.setCode(code); await strudelMirror.evaluate();
    const p=strudelMirror.repl.state.pattern;
    return {error:strudelMirror.repl.state.evalError?.message,
      haps:p?.queryArc(0,2).map(h=>h.value),started:strudelMirror.repl.state.started};
  },pattern);
  console.log('Pattern evaluated');
  assert(!report.pattern.error,report.pattern.error);assert(report.pattern.started);
  assert(new Set(report.pattern.haps.map(v=>v.mbposition)).size===3);
  assert(new Set(report.pattern.haps.map(v=>v.mbdecay)).size===2);
  const read=()=>page.evaluate(async()=>{
    const a=new Float32Array(mbAnalyser.fftSize);mbAnalyser.getFloatTimeDomainData(a);
    return {status:await modalBody.status(),rms:Math.sqrt(a.reduce((s,v)=>s+v*v,0)/a.length),
      sameNode:modalBody.node===mbFirstNode,error:strudelMirror.repl.state.schedulerError?.message};
  });
  report.samples=[];
  for(let i=0;i<5;i++){await page.waitForTimeout(1000);report.samples.push(await read())}
  assert(report.samples.some(x=>x.rms>1e-5));
  assert(report.samples.at(-1).status.events>20);
  // The delivered file, followed by a rapid pattern update while still running.
  await page.evaluate(async code=>{strudelMirror.setCode(code);await strudelMirror.evaluate()},
    fs.readFileSync('out/strudel-v2.9.1/Modal-Body-Testpattern-v2.9.1.txt','utf8'));
  await page.waitForTimeout(3000);report.deliveredExample=await read();
  assert(report.deliveredExample.sameNode);assert(report.deliveredExample.rms>1e-5);
  await page.evaluate(async()=>{
    strudelMirror.setCode("await globalThis.loadMyModalBody()\nsetcpm(120)\ns('modalbody').fast(64).mbvolume(0.08)");
    await strudelMirror.evaluate();
  });
  await page.waitForTimeout(2000);report.rapid=await read();
  assert(report.rapid.status.events-report.deliveredExample.status.events>180);
  assert.equal(report.rapid.status.nonfinite,0);assert(report.rapid.sameNode);
  await page.evaluate(()=>strudelMirror.repl.stop());await page.waitForTimeout(200);
  report.stopped=await read();assert(report.stopped.rms<1e-6);assert.equal(report.stopped.status.pending,0);
  await page.evaluate(prebake); // Pasting/re-running the prebake must be idempotent too.
  await page.evaluate(async code=>{strudelMirror.setCode(code);await strudelMirror.evaluate()},pattern);
  await page.waitForTimeout(1500);report.restarted=await read();
  assert(report.restarted.sameNode);assert.equal(report.restarted.status.initializations,1);
  assert(report.restarted.status.events>report.stopped.status.events);
  assert(report.restarted.rms>1e-5);
  // All individual methods exist on Pattern and preserve numeric controls.
  report.methods=await page.evaluate(()=>modalBody.schema.parameters.map(p=>{
    const h=s('modalbody')[p.method](p.init).queryArc(0,1)[0];
    return {method:p.method,pass:h.value[p.method]===p.init};
  }));
  assert(report.methods.every(x=>x.pass));
  await page.evaluate(()=>strudelMirror.repl.stop());

  report.multi={};
  report.multi.initialize=await page.evaluate(async()=>{
    const compiled=globalThis.__modalBodyV291.compiled;
    const [a,b]=await Promise.all([loadMyModalBody({instances:2}),loadMyModalBody({instances:2})]);
    const original=a.node, second=a.getInstance(1);
    globalThis.mbSecondNode=second.node;
    const analyser=a.context.createAnalyser();analyser.fftSize=2048;second.output.connect(analyser);
    globalThis.mbSecondAnalyser=analyser;
    await loadMyModalBody(); // Smaller/default requests retain already loaded bodies.
    return {sameManager:a===b,ids:a.instanceIds,firstPreserved:original===mbFirstNode,
      distinct:original!==second.node,sameCompiled:compiled===globalThis.__modalBodyV291.compiled,
      statuses:await a.statusAll()};
  });
  const init=report.multi.initialize;
  assert(init.sameManager && init.firstPreserved && init.distinct && init.sameCompiled);
  assert.deepEqual(init.ids,[0,1]);assert.equal(init.statuses[1].events,0);
  const readAll=()=>page.evaluate(async()=>({statuses:await modalBody.statusAll(),
    rms:[mbAnalyser,mbSecondAnalyser].map(analyser=>{
      const a=new Float32Array(analyser.fftSize);analyser.getFloatTimeDomainData(a);
      return Math.sqrt(a.reduce((sum,v)=>sum+v*v,0)/a.length);
    }),sameNodes:modalBody.node===mbFirstNode && modalBody.getInstance(1).node===mbSecondNode,
    error:strudelMirror.repl.state.schedulerError?.message}));
  await page.evaluate(async code=>{strudelMirror.setCode(code);await strudelMirror.evaluate()},pattern);
  await page.waitForTimeout(1000);report.multi.onlyFirst=await readAll();
  assert(report.multi.onlyFirst.rms[0]>1e-5);
  assert.equal(report.multi.onlyFirst.rms[1],0);assert.equal(report.multi.onlyFirst.statuses[1].events,0);

  // Query mini notation and group/direct precedence through Warm's real transpiler.
  report.multi.routing=await page.evaluate(async()=>{
    strudelMirror.setCode('await globalThis.loadMyModalBody({instances:2})\ns("modalbody*8").mbparams({instance:1,volume:0.08}).mbinstance("0 1")');
    await strudelMirror.evaluate();
    return {error:strudelMirror.repl.state.evalError?.message,
      haps:strudelMirror.repl.state.pattern?.queryArc(0,1).map(h=>h.value)};
  });
  assert(!report.multi.routing.error,report.multi.routing.error);
  assert.deepEqual([...new Set(report.multi.routing.haps.map(v=>v.mbinstance))].sort(),[0,1]);
  assert(report.multi.routing.haps.every(v=>v.mbparams.instance===1));
  await page.waitForTimeout(1000);report.multi.routed=await readAll();
  assert(report.multi.routed.statuses[0].events>report.multi.onlyFirst.statuses[0].events);
  assert(report.multi.routed.statuses[1].events>0);
  await page.evaluate(async()=>{
    strudelMirror.setCode('await globalThis.loadMyModalBody({instances:2})\ns("modalbody*8").mbparams({instance:1,volume:0.08})');
    await strudelMirror.evaluate();
  });
  await page.waitForTimeout(1000);report.multi.grouped=await readAll();
  assert(report.multi.grouped.statuses[1].events>report.multi.routed.statuses[1].events);
  // Evaluate the delivered, standalone multi-instance example as real music.
  const multiPattern=fs.readFileSync('out/strudel-v2.9.1/Modal-Body-Multi-Testpattern-v2.9.1.txt','utf8');
  report.multi.pattern=await page.evaluate(async code=>{
    strudelMirror.setCode(code);await strudelMirror.evaluate();
    return {error:strudelMirror.repl.state.evalError?.message,
      haps:strudelMirror.repl.state.pattern?.queryArc(0,2).map(h=>h.value)};
  },multiPattern);
  assert(!report.multi.pattern.error,report.multi.pattern.error);
  assert.deepEqual([...new Set(report.multi.pattern.haps.map(v=>v.mbinstance))].sort(),[0,1]);
  await page.waitForTimeout(2000);report.multi.playing=await readAll();
  assert(report.multi.playing.rms.every(v=>v>1e-5));
  assert.equal(report.multi.playing.statuses[0].parameters.frequency,220);
  assert.equal(report.multi.playing.statuses[1].parameters.frequency,110);
  assert.notEqual(report.multi.playing.statuses[0].parameters.material,report.multi.playing.statuses[1].parameters.material);
  assert(report.multi.playing.statuses[1].events>3);

  await page.evaluate(()=>modalBody.getInstance(1).stop());
  await page.waitForTimeout(250);report.multi.individualStop=await readAll();
  assert(report.multi.individualStop.rms[0]>1e-5);assert(report.multi.individualStop.rms[1]<1e-6);
  await page.evaluate(()=>strudelMirror.repl.stop());await page.waitForTimeout(250);
  report.multi.stopped=await readAll();
  assert(report.multi.stopped.rms.every(v=>v<1e-6));
  assert(Object.values(report.multi.stopped.statuses).every(s=>s.pending===0 && s.parameters.auto===0));

  report.multi.inputErrors=await page.evaluate(async()=>{
    const messages=[];
    for(const n of [0,9,1.5]) try { await loadMyModalBody({instances:n}); } catch(e) { messages.push(e.message); }
    for(const n of [-1,8,2]) try { modalBody.event(getAudioContext().currentTime+1,{mbinstance:n}); } catch(e) { messages.push(e.message); }
    return messages;
  });
  assert.equal(report.multi.inputErrors.length,6);
  assert(report.multi.inputErrors.at(-1).includes('instances: 3'));
  await page.evaluate(prebake);
  await page.evaluate(async code=>{strudelMirror.setCode(code);await strudelMirror.evaluate()},multiPattern);
  await page.waitForTimeout(1500);report.multi.restarted=await readAll();
  assert(report.multi.restarted.sameNodes);assert(report.multi.restarted.rms.every(v=>v>1e-5));
  assert(Object.values(report.multi.restarted.statuses).every(s=>s.initializations===1 && s.nonfinite===0));
  await page.evaluate(()=>strudelMirror.repl.stop());

  // Capture the actual parameter transactions sent to body 0 by Warm's sound callback.
  await page.evaluate(()=>{
    globalThis.mbPitchEvents=[];
    const port=modalBody.node.port,post=port.postMessage.bind(port);
    const frequencyID=modalBody.schema.parameters.find(p=>p.key==='frequency').id;
    port.postMessage=function(message,...args) {
      if(message.type==='event') mbPitchEvents.push({frequency:message.event.values[frequencyID],frame:message.event.frame});
      return post(message,...args);
    };
  });
  report.pitch=[];
  const cMajor=[130.8127826503,164.8137784564,195.9977179909,261.6255653006];
  const defaultHz=await page.evaluate(()=>modalBody.schema.parameters.find(p=>p.key==='frequency').init);
  const variants=[
    ['names',fs.readFileSync('out/strudel-v2.9.1/Modal-Body-Noten-Testpattern-v2.9.1.txt','utf8'),cMajor],
    ['midi','note("48 52 55 60").s("modalbody").mbvolume(0.2)',cMajor],
    ['scale','n("0 2 4 7").scale("C3:major").s("modalbody").mbvolume(0.2)',cMajor],
    ['explicit','note("c3 e3 g3 c4").s("modalbody").mbfrequency(330).mbvolume(0.2)',[330]],
    ['grouped','note("c3 e3 g3 c4").s("modalbody").mbparams({frequency:220,volume:0.2})',[220]],
    ['default','s("modalbody*4").mbvolume(0.2)',[defaultHz]],
  ];
  for(const [name,body,expected] of variants) {
    await page.evaluate(async code=>{
      mbPitchEvents.length=0;strudelMirror.setCode(code);await strudelMirror.evaluate();
      if(strudelMirror.repl.state.evalError) throw strudelMirror.repl.state.evalError;
    },name==='names'?body:'await globalThis.loadMyModalBody()\nsetcpm(120)\n'+body);
    await page.waitForTimeout(1500);
    const result=await read();
    const events=await page.evaluate(()=>mbPitchEvents);
    assert(events.length>=4,name+' did not schedule enough events');
    assert(events.every(e=>expected.some(hz=>Math.abs(hz-e.frequency)<1e-6)),name+' sent an unexpected frequency');
    assert(expected.every(hz=>events.some(e=>Math.abs(hz-e.frequency)<1e-6)),name+' missed a note');
    assert(result.rms>1e-5);assert(!result.error,result.error);
    assert(result.sameNode);assert.equal(result.status.initializations,1);assert.equal(result.status.nonfinite,0);
    report.pitch.push({name,events,...result});
  }
  await page.evaluate(()=>strudelMirror.repl.stop());
  assert.equal(errors.length,0,errors.join('\n'));
  fs.writeFileSync('build/strudel/browser-validation.json',JSON.stringify(report,null,2)+'\n');
  console.log(JSON.stringify({browser:report.browser,rate:48000,methods:report.methods.length,
    first:report.samples.at(-1),stopped:report.stopped,restarted:report.restarted,errors},null,2));
} finally { clearTimeout(watchdog);await browser.close(); }
