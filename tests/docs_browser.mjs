// End-to-end static PWA checks, served under a GitHub Pages project prefix.
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import http from 'node:http';
import crypto from 'node:crypto';
import assert from 'node:assert/strict';
import {chromium} from '../build/strudel-tools/node_modules/playwright/index.mjs';
const root=fs.mkdtempSync(path.join(os.tmpdir(),'modal-body-docs-'));
fs.cpSync('docs',root,{recursive:true});
const base='/ModalBody/';let failAsset=false;
const mime={'.html':'text/html; charset=utf-8','.css':'text/css','.js':'text/javascript','.json':'application/json','.webmanifest':'application/manifest+json','.png':'image/png','.jpg':'image/jpeg','.wav':'audio/wav','.txt':'text/plain; charset=utf-8'};
const server=http.createServer((req,res)=>{
 const pathname=decodeURIComponent(new URL(req.url,'http://localhost').pathname);
 if(!pathname.startsWith(base)){res.writeHead(404);res.end();return;}
 const relative=pathname.slice(base.length)||'index.html';
 const file=path.resolve(root,relative);
 if(!file.startsWith(root+path.sep)||failAsset&&relative==='assets/audio/body-36.wav'||!fs.existsSync(file)||fs.statSync(file).isDirectory()){res.writeHead(404);res.end();return;}
 res.writeHead(200,{'Content-Type':mime[path.extname(file)]||'application/octet-stream','Cache-Control':'no-store'});fs.createReadStream(file).pipe(res);
});
await new Promise(resolve=>server.listen(0,'127.0.0.1',resolve));
const url=`http://127.0.0.1:${server.address().port}${base}`;
const browser=await chromium.launch({headless:true,args:['--no-sandbox','--autoplay-policy=no-user-gesture-required']});
const errors=[];const report={url,checks:[],screenshots:[]};
const context=await browser.newContext({viewport:{width:1440,height:1050},colorScheme:'light'});
await context.grantPermissions(['clipboard-read','clipboard-write']);
context.on('page',page=>page.on('pageerror',error=>errors.push(error.message)));
const page=await context.newPage();
const watchdog=setTimeout(()=>{console.error('PWA checks exceeded 180s');browser.close();},180000);
try{
 await page.goto(url);await page.waitForFunction(()=>window.MODAL_BODY&&navigator.serviceWorker);
 await page.waitForFunction(()=>document.querySelector('#offline-state').textContent==='Offline bereit',{timeout:30000});
 await page.reload();await page.waitForFunction(()=>navigator.serviceWorker.controller);
 assert.equal(await page.locator('.instrument-card').count(),37);
 assert.equal(await page.locator('.parameter-card').count(),53);
 const revision=await page.locator('meta[name=modal-release]').getAttribute('content');
 await page.screenshot({animations:'disabled',path:'build/docs-desktop.png',fullPage:true});report.screenshots.push('build/docs-desktop.png');
 report.checks.push('37 atlas profiles; 53 parameters; initial complete offline cache');
 await page.locator('#search').fill('mbstiffness');
 await page.getByRole('link',{name:/String Stiffness/}).click();
 await page.waitForURL(/#param-stiffness$/);assert(await page.locator('#param-stiffness').isVisible());
 await page.locator('#search').fill('Hohlraumvolumen');assert((await page.locator('#search-list a').count())>0);
 await page.locator('#search').fill('<img onerror=alert(1)>');assert.equal(await page.locator('#search-list img').count(),0);
 await page.locator('#search').fill('');report.checks.push('Full-document search, deep links, hostile query treated as text');
 await page.goto(url+'#atlas');await page.locator('#atlas-filter').selectOption({label:'Luftsäulen'});assert.equal(await page.locator('.instrument-card:visible').count(),2);
 await page.goto(url+'#strudel');await page.locator('.copy:visible').first().click();
 assert((await page.evaluate(()=>navigator.clipboard.readText())).includes('loadMyModalBody'));
 await page.goto(url+'#labor');const before=await page.locator('#spectrum').innerHTML();
 await page.locator('#lab-harmonicity').fill('0.8');assert.notEqual(await page.locator('#spectrum').innerHTML(),before);
 await page.locator('#lab-decay-control').fill('1.5');assert((await page.locator('#decay-description').textContent()).includes('1,5'));
 await page.locator('#lab-position').fill('1');assert((await page.locator('#membrane-description').textContent()).includes('0'));
 report.checks.push('Atlas filters; clipboard; all three interactive SVG diagrams');
 // Decode every actual waveform and verify non-silence and bounded output.
 report.audio=await page.evaluate(async()=>{
  const context=new OfflineAudioContext(1,1,22050);let count=0,minPeak=1,maxPeak=0;
  for(const body of MODAL_BODY.atlas){
   const response=await fetch(body.audio);if(!response.ok)throw Error('Missing audio '+body.id);
   const audio=await context.decodeAudioData(await response.arrayBuffer());
   if(audio.numberOfChannels!==1||audio.length!==66150)throw Error('Invalid WAV format');
   let peak=0;for(const value of audio.getChannelData(0)){if(!Number.isFinite(value))throw Error('nonfinite');peak=Math.max(peak,Math.abs(value));}
   if(peak<1e-5||peak>.981)throw Error('Invalid peak');count++;minPeak=Math.min(minPeak,peak);maxPeak=Math.max(maxPeak,peak);
  }return {count,minPeak,maxPeak};
 });
 await page.goto(url+'#instrument-13');await page.locator('#instrument-13 audio').evaluate(audio=>audio.play());await page.waitForTimeout(350);
 assert(await page.locator('#instrument-13 audio').evaluate(audio=>audio.currentTime>0&&!audio.paused));
 await page.goto(url+'#physik');assert(await page.locator('#instrument-13 audio').evaluate(audio=>audio.paused));
 report.checks.push('37 WAVs decoded, finite/non-silent, audio element playback and route-stop');
 await context.setOffline(true);await page.reload();await page.goto(url+'#instrument-18');
 assert(await page.locator('#instrument-18').isVisible());
 const range=await page.evaluate(async()=>{const r=await fetch('assets/audio/body-18.wav',{headers:{Range:'bytes=0-43'}});return {status:r.status,length:(await r.arrayBuffer()).byteLength,range:r.headers.get('Content-Range')};});
 assert.equal(range.status,206);assert.equal(range.length,44);
 await page.locator('#search').fill('Bessel');assert((await page.locator('#search-list a').count())>0);await page.locator('#search').fill('');
 await page.goto(url+'#instrument-13');await page.waitForFunction(()=>document.querySelector('#instrument-13 img')?.naturalWidth>0);
 report.checks.push('Offline reload, atlas deep link, search, cached photograph, media byte-range response');
 await context.setOffline(false);
 for(const [name,width,height]of[['tablet',820,1180],['iphone',390,844],['small-iphone',320,640]]){
  await page.setViewportSize({width,height});await page.goto(url+'#start');
  assert(await page.evaluate(()=>document.documentElement.scrollWidth<=innerWidth),'Horizontal overflow '+name);
  if(name==='iphone')await page.screenshot({animations:'disabled',path:'build/docs-iphone-start.png',fullPage:false});
  if(width<761){await page.locator('#menu-toggle').click();assert.equal(await page.locator('#menu-toggle').getAttribute('aria-expanded'),'true');await page.locator('[data-nav=atlas]').click();await page.locator('#atlas').waitFor({state:'visible'});}
  await page.screenshot({animations:'disabled',path:`build/docs-${name}.png`,fullPage:true});report.screenshots.push(`build/docs-${name}.png`);
  for(const hash of ['atlas','parameter','physik','labor','strudel','quellen','instrument-13','instrument-34']){
   await page.goto(url+'#'+hash);
   await page.waitForFunction(hash=>!document.getElementById(hash).closest('section').hidden,hash);
   assert(await page.evaluate(()=>document.documentElement.scrollWidth<=innerWidth),'Horizontal overflow '+name+' '+hash);
  }
  if(name==='iphone'){await page.goto(url+'#instrument-13');await page.screenshot({animations:'disabled',path:'build/docs-iphone-detail.png',fullPage:false});}
 }
 await page.setViewportSize({width:1440,height:1050});await page.goto(url+'#start');
 await page.locator('#theme-toggle').click();await page.locator('#theme-toggle').click();
 assert.equal(await page.locator('html').getAttribute('data-theme'),'dark');
 await page.reload();assert.equal(await page.locator('html').getAttribute('data-theme'),'dark');
 await page.screenshot({animations:'disabled',path:'build/docs-dark.png',fullPage:true});report.screenshots.push('build/docs-dark.png');
 report.checks.push('Desktop/tablet/390px/320px layouts, mobile navigation, persisted dark theme');
 // A second tab remains on the old release until it accepts the update itself.
 const second=await context.newPage();await second.goto(url+'#strudel');await second.waitForFunction(()=>navigator.serviceWorker.controller);
 await page.waitForTimeout(300);
 function publishFixture(suffix){
  const next=revision+'-'+suffix;
  let html=fs.readFileSync(path.join(root,'index.html'),'utf8').replace(/name="modal-release" content="[^"]+"/,`name="modal-release" content="${next}"`);
  fs.writeFileSync(path.join(root,'index.html'),html);
  fs.appendFileSync(path.join(root,'data.js'),`\nwindow.UPDATE_SENTINEL='${suffix}';\n`);
  let sw=fs.readFileSync(path.join(root,'sw.js'),'utf8').replace(/const REVISION = '[^']+';/,`const REVISION = '${next}';`);
  const hashes=JSON.parse(sw.match(/const HASHES = (.*);/)[1]);
  for(const file of ['index.html','data.js'])hashes[file]=crypto.createHash('sha256').update(fs.readFileSync(path.join(root,file))).digest('hex');
  hashes['./']=hashes['index.html'];sw=sw.replace(/const HASHES = .*;/,'const HASHES = '+JSON.stringify(hashes)+';');fs.writeFileSync(path.join(root,'sw.js'),sw);return next;
 }
 const next=publishFixture('release2');
 await page.evaluate(async()=>{const r=await navigator.serviceWorker.getRegistration();await r.update();});
 await page.waitForFunction(async()=>!!(await navigator.serviceWorker.getRegistration()).waiting,{timeout:30000});
 assert.equal(await page.locator('meta[name=modal-release]').getAttribute('content'),revision);
 await page.locator('#dismiss-update').click();assert(await page.locator('#update-banner').isHidden());
 await page.locator('#check-update').click();await page.locator('#apply-update').click();
 await page.waitForFunction(next=>document.querySelector('meta[name=modal-release]').content===next,next,{timeout:30000});
 assert.equal(await second.locator('meta[name=modal-release]').getAttribute('content'),revision);
 assert(!(await second.evaluate(async()=>await(await fetch('data.js')).text())).includes('UPDATE_SENTINEL'));
 assert(await second.locator('#update-banner').isVisible());
 await second.locator('#apply-update').click();
 await second.waitForFunction(next=>document.querySelector('meta[name=modal-release]').content===next,next,{timeout:30000});
 report.checks.push('New release waits; Later preserves session; explicit activation; other tab keeps old cached assets until its own update');
 failAsset=true;publishFixture('broken');
 const failed=await page.evaluate(async()=>{
  const r=await navigator.serviceWorker.getRegistration();
  const redundant=new Promise(resolve=>{r.addEventListener('updatefound',()=>{const w=r.installing;w.addEventListener('statechange',()=>{if(w.state==='redundant')resolve(true);});},{once:true});});
  await r.update();return redundant;
 });assert(failed);assert.equal(await page.locator('meta[name=modal-release]').getAttribute('content'),next);
 await context.setOffline(true);await page.reload();assert.equal(await page.locator('meta[name=modal-release]').getAttribute('content'),next);
 report.checks.push('Incomplete deployment rejected; previous complete release still reloads offline');
 assert.deepEqual(errors,[]);report.pageErrors=errors;report.passed=true;
 fs.writeFileSync('build/docs-validation.json',JSON.stringify(report,null,2)+'\n');console.log(JSON.stringify(report,null,2));
}finally{clearTimeout(watchdog);await browser.close();server.close();fs.rmSync(root,{recursive:true,force:true});}
