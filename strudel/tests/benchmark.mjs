import fs from 'node:fs';
import os from 'node:os';
import {ModalBodyRenderer} from '../src/renderer.mjs';
import {resolveModalBodyParameters as resolve} from '../src/parameters.mjs';
const schema=JSON.parse(fs.readFileSync('out/strudel-v2.9.1/modalbody-v2.9.1.json'));
const module=await WebAssembly.compile(fs.readFileSync('out/strudel-v2.9.1/modalbody-v2.9.1.wasm'));
const report={cpu:os.cpus()[0].model,platform:os.platform(),node:process.version,rate:48000,
  sourceSHA256:schema.sourceSHA256,integrationSHA256:schema.integrationSHA256,
  note:'Wall-clock offline measurements after warmup; host scheduling included; not an audio-underrun counter.',cases:[]};
for(const [name,block,spacing,changes,instances=1] of [
  ['steady 8 hits/s',128,6000,false],['rapid 187.5 hits/s',128,256,false],
  ['all controls changing 8 hits/s',128,6000,true],['small blocks 8 hits/s',64,6000,false],
  ['small blocks + changes 8 hits/s',64,6000,true],['16-sample blocks',16,6000,false],
  ['2 bodies, 8 hits/s each',128,6000,false,2],['4 bodies, 8 hits/s each',128,6000,false,4]]) {
  const renderers=Array.from({length:instances},()=>new ModalBodyRenderer(module,schema,48000));
  const output=[new Float32Array(block),new Float32Array(block)];
  const duration=48000*6,warmup=48000*2,times=[];let next=0,number=0;
  for(let f=0;f<duration;f+=block) {
    while(next<f+block) {
      const params=changes?Object.fromEntries(schema.parameters.filter(p=>p.key!=='hit'&&p.key!=='auto')
        .map(p=>[p.key,p.min+(p.max-p.min)*(0.1+0.8*((number*17+p.id*7)%101)/100)])):{};
      renderers.forEach((renderer,i)=>renderer.enqueue({frame:next,...resolve(schema,
        {mbparams:instances===1?params:{...params,material:i*9,frequency:110*(i+1)}})}));
      next+=spacing;number++;
    }
    const start=performance.now();renderers.forEach(renderer=>renderer.render(output,f));const elapsed=performance.now()-start;
    if(f>=warmup)times.push(elapsed);
  }
  times.sort((a,b)=>a-b);const deadline=1000*block/48000;
  const item={name,instances,block,deadlineMs:deadline,meanMs:times.reduce((a,b)=>a+b)/times.length,
    p50Ms:times[Math.floor(times.length*.5)],p99Ms:times[Math.floor(times.length*.99)],maxMs:times.at(-1),
    overDeadline:times.filter(t=>t>deadline).length,blocks:times.length,status:renderers.map(renderer=>renderer.status())};
  item.averageBudgetPercent=item.meanMs/deadline*100;report.cases.push(item);
  console.log(JSON.stringify({...item,status:undefined}));
}
fs.writeFileSync('build/strudel/benchmark.json',JSON.stringify(report,null,2)+'\n');
