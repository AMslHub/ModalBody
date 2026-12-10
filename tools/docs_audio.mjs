// Render genuine DSP previews offline; no audio approximation or third-party samples.
import fs from 'node:fs';
import crypto from 'node:crypto';
import {ModalBodyRenderer} from '../strudel/src/renderer.mjs';
const schema=JSON.parse(fs.readFileSync('out/strudel-v2.9.1/modalbody-v2.9.1.json'));
const atlas=JSON.parse(fs.readFileSync('docs/atlas.json'));
const module=await WebAssembly.compile(fs.readFileSync('out/strudel-v2.9.1/modalbody-v2.9.1.wasm'));
const rate=22050,length=rate*3,block=128;
const output='docs/assets/audio';fs.mkdirSync(output,{recursive:true});
const report={dspVersion:schema.version,sourceSHA256:schema.sourceSHA256,
 wasmSHA256:crypto.createHash('sha256').update(fs.readFileSync('out/strudel-v2.9.1/modalbody-v2.9.1.wasm')).digest('hex'),
 sampleRate:rate,channels:1,seconds:3,format:'PCM signed 16-bit WAV',normalization:false,clips:[]};
for(const body of atlas){
 const renderer=new ModalBodyRenderer(module,schema,rate);
 const values=schema.parameters.map(p=>body.preset[p.key]??p.init);
 renderer.enqueue({frame:0,values,trigger:true});
 const pcm=Buffer.alloc(length*2);let peak=0,sum=0;
 for(let offset=0;offset<length;offset+=block){
  const n=Math.min(block,length-offset),channels=[new Float32Array(n),new Float32Array(n)];
  renderer.render(channels,offset);
  for(let i=0;i<n;i++){
   const value=(channels[0][i]+channels[1][i])*.5;
   if(!Number.isFinite(value)||Math.abs(value)>.981)throw Error('Invalid DSP audio: '+body.name);
   peak=Math.max(peak,Math.abs(value));sum+=value*value;
   pcm.writeInt16LE(Math.round(Math.max(-1,Math.min(1,value))*32767),(offset+i)*2);
  }
 }
 if(peak<1e-5)throw Error('Silent preview: '+body.name);
 const header=Buffer.alloc(44);header.write('RIFF',0);header.writeUInt32LE(36+pcm.length,4);header.write('WAVEfmt ',8);
 header.writeUInt32LE(16,16);header.writeUInt16LE(1,20);header.writeUInt16LE(1,22);header.writeUInt32LE(rate,24);
 header.writeUInt32LE(rate*2,28);header.writeUInt16LE(2,32);header.writeUInt16LE(16,34);header.write('data',36);header.writeUInt32LE(pcm.length,40);
 const data=Buffer.concat([header,pcm]);fs.writeFileSync('docs/'+body.audio,data);
 report.clips.push({id:body.id,name:body.name,file:body.audio,preset:body.preset,peak,rms:Math.sqrt(sum/length),sha256:crypto.createHash('sha256').update(data).digest('hex')});
 console.log(`${body.id.toString().padStart(2,'0')} ${body.name}: peak ${peak.toFixed(5)}`);
}
fs.writeFileSync(output+'/render-report.json',JSON.stringify(report,null,2)+'\n');
