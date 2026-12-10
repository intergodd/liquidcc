// Run after scripts/preview.sh; dependencies live only in ignored work/browser.
const {chromium}=require('../work/browser/node_modules/playwright');
const {PNG}=require('../work/browser/node_modules/pngjs');
const assert=require('node:assert/strict');
const fs=require('node:fs');
function difference(a,b){const x=PNG.sync.read(a),y=PNG.sync.read(b);assert.equal(x.width,y.width);let changed=0,total=0;for(let i=0;i<x.data.length;i+=4){let d=0;for(let k=0;k<3;k++)d+=Math.abs(x.data[i+k]-y.data[i+k]);if(d>12)changed++;total+=d;}return {changed,mean:total/(x.width*x.height*3)};}
(async()=>{
 const browser=await chromium.launch({headless:true,args:['--no-sandbox','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
 const page=await browser.newPage({viewport:{width:1280,height:1100},deviceScaleFactor:2});
 const errors=[];page.on('pageerror',e=>errors.push(e.message));
 await page.goto(process.env.LIQUIDCC_URL||'http://127.0.0.1:8765');
 await page.waitForFunction(()=>window.LiquidCCLab?.draws>0);
 assert.equal(await page.evaluate(()=>LiquidCCLab.error),'');
 assert.equal(await page.evaluate(()=>LiquidCCLab.rects.length),18);
 console.log('PASS: WebGL2 compile/link and 18 module surfaces');
 async function range(id,value){await page.locator('#'+id).evaluate((e,v)=>{e.value=v;e.dispatchEvent(new Event('input',{bubbles:true}));},String(value));await page.waitForTimeout(100);}
 await page.selectOption('#background','grid');await range('lens',0);const flat=await page.locator('#scene').screenshot({scale:'css'});
 await range('lens',100);const lens=await page.locator('#scene').screenshot({scale:'css'});const diff=difference(flat,lens);assert(diff.changed>1000);assert(diff.mean>.2);console.log('PASS: lens changes sampled grid pixels:',JSON.stringify(diff));
 await page.selectOption('#profile','eco');await range('lens',0);const eco0=await page.locator('#scene').screenshot({scale:'css'});await range('lens',100);const eco1=await page.locator('#scene').screenshot({scale:'css'});assert.equal(difference(eco0,eco1).changed,0);console.log('PASS: Eco disables lens displacement');
 await page.selectOption('#profile','balanced');await page.locator('#texture').uncheck();assert.match(await page.locator('#status').textContent(),/отключено/);assert(await page.locator('#phone').evaluate(e=>e.classList.contains('fallback')));console.log('PASS: missing texture selects material fallback');
 await page.locator('#reset').click();await page.waitForTimeout(100);const glass=await page.locator('#phone').screenshot();await page.locator('#blur').click();const blur=await page.locator('#phone').screenshot();assert(difference(glass,blur).changed>5000);console.log('PASS: Liquid Glass differs from ordinary blur');
 const wifi=page.getByRole('button',{name:'Wi-Fi',exact:true});assert.equal(await wifi.getAttribute('aria-pressed'),'true');await wifi.click();assert.equal(await wifi.getAttribute('aria-pressed'),'false');
 const brightness=page.getByRole('slider',{name:'Яркость',exact:true});await brightness.evaluate(e=>{e.value='79';e.dispatchEvent(new Event('input',{bubbles:true}));});assert.equal(await brightness.inputValue(),'79');console.log('PASS: demo toggles and slider remain interactive');
 await page.locator('#close').click();const count=await page.evaluate(()=>LiquidCCLab.draws);await page.waitForTimeout(200);assert.equal(await page.evaluate(()=>LiquidCCLab.draws),count);await page.locator('#open').click();await page.waitForTimeout(100);assert((await page.evaluate(()=>LiquidCCLab.draws))>count);console.log('PASS: no draws while closed; render resumes on open');
 await page.locator('#reset').click();await page.reload();await page.waitForFunction(()=>window.LiquidCCLab?.draws>0);await page.waitForTimeout(150);await page.screenshot({path:'outputs/LiquidCC-preview.png'});await page.locator('#phone').screenshot({path:'outputs/LiquidCC-iPhone11.png'});
 await page.setViewportSize({width:390,height:844});await page.emulateMedia({reducedMotion:'reduce'});await page.waitForTimeout(100);
 assert(await page.evaluate(()=>document.documentElement.scrollWidth<=innerWidth));assert.equal(await page.locator('.module').first().evaluate(e=>getComputedStyle(e).transitionDuration),'0s');console.log('PASS: mobile width 390 and Reduce Motion');
 await page.selectOption('#background','light');await page.selectOption('#profile','ultra');await page.waitForTimeout(100);assert.equal(await page.evaluate(()=>LiquidCCLab.error),'');
 // Simulate GPU context loss. UI must remain usable with fallback materials.
 await page.evaluate(()=>document.querySelector('#scene').getContext('webgl2').getExtension('WEBGL_lose_context').loseContext());await page.waitForTimeout(150);assert(await page.locator('#phone').evaluate(e=>e.classList.contains('fallback')));await wifi.click();console.log('PASS: context loss fallback retains input');
 assert.deepEqual(errors,[]);console.log('PASS: zero page errors');
 await browser.close();
})().catch(e=>{console.error(e);process.exit(1)});
