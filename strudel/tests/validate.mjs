import assert from 'node:assert/strict';
import fs from 'node:fs';
import {execFileSync} from 'node:child_process';
import {ModalBodyRenderer} from '../src/renderer.mjs';
import {resolveModalBodyParameters as resolve, resolveModalBodyInstance as instance} from '../src/parameters.mjs';

const dir = 'out/strudel-v2.9.1/';
const schema = JSON.parse(fs.readFileSync(dir+'modalbody-v2.9.1.json'));
const module = await WebAssembly.compile(fs.readFileSync(dir+'modalbody-v2.9.1.wasm'));
assert.deepEqual(WebAssembly.Module.imports(module),[], 'Playback must not require external WASM imports');
const report = {sourceSHA256:schema.sourceSHA256, integrationSHA256:schema.integrationSHA256, rate:48000, tests:[]};
const defaults = schema.parameters.map(p=>p.init);
const id = key=>schema.parameters.findIndex(p=>p.key===key);
function event(frame, params={}, trigger=true) {
  return {frame,...resolve(schema,{mbparams:params}),trigger};
}
function render(events, frames, sizes=[128], mod=module) {
  const renderer = new ModalBodyRenderer(mod,schema,48000);
  events.forEach(e=>renderer.enqueue(structuredClone(e)));
  const audio = new Float32Array(frames*2);
  for(let f=0,k=0;f<frames;k++) {
    const n=Math.min(frames-f,sizes[k%sizes.length]);
    const out=[new Float32Array(n),new Float32Array(n)];
    renderer.render(out,f);
    for(let i=0;i<n;i++) { audio[2*(f+i)]=out[0][i];audio[2*(f+i)+1]=out[1][i]; }
    f+=n;
  }
  assert.equal(renderer.stats.nonfinite,0);
  assert.equal(renderer.status().initializations,1);
  return {audio,renderer};
}
assert.equal(schema.parameters.length,53);
assert.equal(schema.defaultModes,96); assert.equal(schema.maxBanks,4);
for(const [key,count] of [['material',37],['excitation',10],['chord',36]])
  assert.equal(new Set(Object.values(schema.parameters[id(key)].symbols)).size,count);
assert.deepEqual(resolve(schema,{}).values,defaults);
assert.equal(resolve(schema,{mbmaterial:'Steel Plate'}).values[id('material')],9);
assert.equal(resolve(schema,{mbexcitation:'particle'}).values[id('excitation')],7);
assert.equal(resolve(schema,{mbchord:'min7'}).values[id('chord')],12);
assert.equal(resolve(schema,{mbchord:'7'}).values[id('chord')],7);
assert.equal(resolve(schema,{mbparams:{decay:2},mbdecay:0.5}).values[id('decay')],0.5);
assert.throws(()=>resolve(schema,{mbparams:{typo:1}}));
assert.throws(()=>resolve(schema,{mbdecay:NaN}));
report.tests.push('53 parameters, complete symbol sets, defaults, precedence, input rejection');
// Test adapter priority independently of Strudel; its real converter is exercised in the browser.
const convertNote = note => note === 'a4' ? 440 : 440 * 2 ** ((Number(note)-69)/12);
assert.equal(resolve(schema,{note:'a4'},convertNote).values[id('frequency')],440);
assert.equal(resolve(schema,{note:69},convertNote).values[id('frequency')],440);
assert.equal(resolve(schema,{note:'57'},convertNote).values[id('frequency')],220);
assert.equal(resolve(schema,{},null).values[id('frequency')],defaults[id('frequency')]);
assert.throws(()=>resolve(schema,{note:'a4'},null),/requires Strudel getFreq/);
for(const bad of [NaN,Infinity,-1,0])
  assert.throws(()=>resolve(schema,{note:'bad'},()=>bad),/Invalid Modal Body note/);
const unused=()=>{throw Error('Explicit frequency must bypass note conversion')};
assert.equal(resolve(schema,{note:'a4',mbfrequency:330},unused).values[id('frequency')],330);
for(const key of ['frequency','mbfrequency',schema.parameters[id('frequency')].label])
  assert.equal(resolve(schema,{note:'a4',mbparams:{[key]:220}},unused).values[id('frequency')],220);
assert.equal(resolve(schema,{note:'a4',mbfrequency:330,mbparams:{frequency:220}},unused).values[id('frequency')],330);
for(const [converted,expected] of [[1,schema.parameters[id('frequency')].min],[1e6,schema.parameters[id('frequency')].max]])
  assert.equal(resolve(schema,{note:69},()=>converted).values[id('frequency')],expected);
report.tests.push('Automatic note-to-frequency adapter: MIDI/name routing, explicit frequency priority, defaults, range and invalid conversion checks');
const noteEvents=[57,60,64,69].map((note,i)=>({frame:17+i*509,...resolve(schema,{note},convertNote)}));
const hzEvents=[57,60,64,69].map((note,i)=>event(17+i*509,{frequency:convertNote(note)}));
assert.deepEqual(render(noteEvents,4096).audio,render(hzEvents,4096).audio);
report.tests.push('Automatic MIDI notes render bit-identical audio to explicit frequencies at the same sample offsets');
assert.equal(instance(),0);
assert.equal(instance({mbinstance:'7'}),7);
assert.equal(instance({mbparams:{instance:1}}),1);
assert.equal(instance({mbparams:{mbinstance:2}}),2);
assert.equal(instance({mbinstance:0,mbparams:{instance:1}}),0);
assert.deepEqual(resolve(schema,{mbparams:{instance:1}}).values,defaults);
for(const bad of [-1,8,1.5,NaN,Infinity,'','bass',true,{},[]])
  assert.throws(()=>instance({mbinstance:bad}));
report.tests.push('Instance routing: default, numeric strings, group routing, direct override and invalid IDs');

// Render independent memories in interleaved audio blocks, against isolated runs.
const schedules=[
  [event(17,{material:'steelplate',frequency:220,decay:3}),event(1023,{material:'bell',frequency:330})],
  [event(17,{material:'wood',frequency:110,decay:0.5}),event(777,{excitation:'particle',frequency:147})],
];
const isolated=schedules.map(events=>render(events,4096,[128]).audio);
const bodies=schedules.map(events=>{
  const body=new ModalBodyRenderer(module,schema,48000);
  events.forEach(e=>body.enqueue(structuredClone(e)));return body;
});
assert.notEqual(bodies[0].wasm.memory,bodies[1].wasm.memory);
for(let frame=0;frame<4096;frame+=128) for(let j=0;j<2;j++) {
  const out=[new Float32Array(128),new Float32Array(128)];bodies[j].render(out,frame);
  for(let i=0;i<128;i++) for(let ch=0;ch<2;ch++)
    assert.equal(out[ch][i],isolated[j][2*(frame+i)+ch]);
}
assert.equal(bodies[0].status().parameters.frequency,330);
assert.equal(bodies[1].status().parameters.frequency,147);
assert(bodies.every(body=>body.status().initializations===1));
report.tests.push('Two independent WASM memories: interleaved rendering bit-identical to isolated bodies, including simultaneous hits and parameter changes');

const timing=[event(17,{material:'steelplate'}),event(141,{excitation:'particle',impact:0.5}),
  event(509,{tuning:'chord',chord:'min7',sympathetic:0.6}),event(777,{frequency:147,position:0.7})];
const reference=render(timing,4096,[256]);
for(const sizes of [[1],[32],[64],[128],[257],[512],[1,17,64,127,256,511]]) {
  const test=render(timing,4096,sizes);
  assert.deepEqual(test.audio,reference.audio,`Block dependence: ${sizes}`);
}
assert(reference.audio.slice(0,34).every(v=>v===0));
assert(reference.audio.slice(34,40).some(v=>v!==0));
assert.equal(reference.renderer.wasm.mb_init(48000),0);
assert.equal(reference.renderer.wasm.mb_get(id('decay')),defaults[id('decay')]);
report.tests.push('Exact event offset 17; bit-identical output for blocks 1/32/64/128/257/512 and changing lengths');

const dense=render([0,1,1,2].map(f=>event(f)),512);
assert.deepEqual(dense.audio,render([0,2,4,6].map(f=>event(f)),512).audio);
assert.equal(dense.renderer.stats.separated,3);
const tail=render([event(0,{decay:3})],1024);
tail.renderer.enqueue(event(100000));tail.renderer.stop();
const tailOut=[new Float32Array(128),new Float32Array(128)];tail.renderer.render(tailOut,1024);
assert(tailOut[0].some(v=>v!==0));assert.equal(tail.renderer.queue.length,0);
const late=render([event(-5)],128);assert.equal(late.renderer.stats.late,1);
report.tests.push('Adjacent/simultaneous triggers serialized at two samples; cancellation and stop preserve tails; late events counted; init idempotent');

// Every body/exciter, every chord, and each individual control changed in isolation.
const cases=[];
for(let material=0;material<37;material++) for(let excitation=0;excitation<10;excitation++)
  cases.push({material,excitation,duration:20,impact:0.5,position:0.13+(material%7)*0.1});
for(let chord=0;chord<36;chord++) cases.push({chord,tuning:1,core:0.4,sympathetic:0.5,cavity:0.3});
for(const p of schema.parameters.filter(p=>p.key!=='hit')) cases.push({[p.key]:p.min+(p.max-p.min)*0.73});
const sweep=cases.map((p,i)=>event(i*769,p));
const total=cases.length*769;
const result=render(sweep,total,[128]);
report.sweep={bodyExciterPairs:370,chords:36,individualControls:52,frames:total,...result.renderer.status()};
report.tests.push('All 37 x 10 combinations, 36 chords, 52 control changes: finite persistent stereo output');

if(fs.existsSync('build/strudel-full/modalbody-v2.9.1.wasm')) {
  const full=await WebAssembly.compile(fs.readFileSync('build/strudel-full/modalbody-v2.9.1.wasm'));
  assert.deepEqual(render(sweep,total,[128],full).audio,result.audio);
  report.tests.push('Selective coefficient updates bit-identical to full Faust coefficient updates across entire sweep');
}

// Native C++ comparison on the same continuous state and event/control sequence.
let schedule=schema.parameters.length+'\n'+schema.parameters.map(p=>p.label).join('\n')+'\n';
for(const e of sweep) {
  const values=e.values.slice();values[0]=1;schedule+='1 '+values.join(' ')+'\n';
  values[0]=0;schedule+='768 '+values.join(' ')+'\n';
}
fs.writeFileSync('build/strudel/native-schedule.txt',schedule);
execFileSync('build/strudel/native-reference',['build/strudel/native-schedule.txt','build/strudel/native.f32','48000']);
const raw=fs.readFileSync('build/strudel/native.f32');
const native=new Float32Array(raw.buffer,raw.byteOffset,raw.length/4);
assert.equal(native.length,result.audio.length);
let squared=0,power=0,max=0,cross=0,wasmPower=0;
for(let i=0;i<native.length;i++) {
  const a=native[i],b=result.audio[i],d=a-b;
  assert(Number.isFinite(a));max=Math.max(max,Math.abs(d));squared+=d*d;power+=a*a;cross+=a*b;wasmPower+=b*b;
}
report.nativeComparison={samples:native.length,maxError:max,rmsError:Math.sqrt(squared/native.length),
  relativeRms:Math.sqrt(squared/power),correlation:cross/Math.sqrt(power*wasmPower)};
fs.writeFileSync('build/strudel/validation.json',JSON.stringify(report,null,2)+'\n');
console.log(JSON.stringify(report,null,2));
assert(report.nativeComparison.relativeRms<0.0001,'Native/WASM drift exceeds 0.01% RMS');
