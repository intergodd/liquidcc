import {GlassRenderer} from './glass.js';
const paths={
 airplane:'<path d="m3 17 7-5-3-7 2-1 6 6 6-1c3 0 3 3 0 3l-6 1-3 7-2 0 1-7-6 2Z" fill="currentColor" stroke="none"/>',
 wifi:'<path d="M3 9a15 15 0 0 1 18 0M6 13a10 10 0 0 1 12 0m-9 4a5 5 0 0 1 6 0"/><circle cx="12" cy="21" r="1" fill="currentColor"/>',
 bluetooth:'<path d="m8 6 9 10-5 5V3l5 5-9 10"/>',
 cellular:'<path d="M4 20v-3m5 3v-6m5 6V9m5 11V4" stroke-width="3"/>',
 airdrop:'<circle cx="12" cy="10" r="2"/><path d="M8 16a7 7 0 1 1 8 0m-11 3a11 11 0 1 1 14 0M12 14l-4 8h8Z"/>',
 airplay:'<path d="m12 14-6 8h12Zm-6 2a8 8 0 1 1 12 0m-15 2a12 12 0 1 1 18 0"/>',
 link:'<path d="m9 8 2-2a5 5 0 0 1 7 7l-2 2m-1 1-2 2a5 5 0 0 1-7-7l2-2m0 7 8-8"/>',
 globe:'<circle cx="12" cy="12" r="10"/><ellipse cx="12" cy="12" rx="4" ry="10"/><path d="M2 12h20M4 6a20 20 0 0 0 16 0M4 18a20 20 0 0 1 16 0"/>',
 lock:'<rect x="6" y="10" width="12" height="11" rx="2" fill="currentColor" stroke="none"/><path d="M9 10V7a3 3 0 0 1 6 0v3M3 8a10 10 0 0 1 18-2m0-4v4h-4"/><path d="M12 14v3" stroke="#fff"/>',
 mirror:'<rect x="3" y="3" width="13" height="14" rx="2" opacity=".4"/><rect x="8" y="8" width="13" height="14" rx="2"/>',
 flashlight:'<path d="M8 2h8v4H8Zm0 6 2 4v9h4v-9l2-4Z" fill="currentColor"/><path d="M12 14v3" stroke="#1c3439"/>',
 camera:'<path d="M3 6h4l2-3h6l2 3h4v15H3Z" fill="currentColor" stroke="none"/><circle cx="12" cy="13" r="4" stroke="#163639" stroke-width="2.5"/><circle cx="19" cy="8" r=".6" fill="#163639"/>',
 moon:'<path d="M20 15A9 9 0 0 1 9 3a9 9 0 1 0 11 12" fill="currentColor" stroke="none"/>',
 battery:'<rect x="2" y="6" width="18" height="12" rx="3"/><path d="M23 10v4"/><rect x="5" y="9" width="5" height="6" rx="1" fill="currentColor" stroke="none"/>',
 record:'<circle cx="12" cy="12" r="10"/><circle cx="12" cy="12" r="5" fill="currentColor" stroke="none"/>',
 qr:'<path d="M3 8V3h5m8 0h5v5M3 16v5h5m8 0h5v-5"/><path d="M7 7h3v3H7Zm7 0h3v3h-3ZM7 14h3v3H7Zm7 0h1v1h2v2h-3Z"/>',
 panel:'<rect x="3" y="4" width="18" height="16" rx="2"/><path d="M10 4h11v16H10Z" fill="currentColor" stroke="none"/>',
 sparkle:'<path d="M11 7h10v14H5V11m0-9 1 3 3 1-3 1-1 3-1-3-3-1 3-1Zm5 7 1 2 2 1-2 1-1 2-1-2-2-1 2-1Z" fill="currentColor"/>',
 layers:'<path d="m12 3 10 6-10 6L2 9Zm-9 10 9 6 9-6M3 17l9 6 9-6"/>',
 sun:'<circle cx="12" cy="12" r="4" fill="currentColor"/><path d="M12 1v2m0 18v2M1 12h2m18 0h2M4 4l2 2m12 12 2 2M4 20l2-2M18 6l2-2"/>',
 volume:'<path d="m3 9 4 0 6-5v16l-6-5H3Z" fill="currentColor"/><path d="M17 8a7 7 0 0 1 0 8m3-11a11 11 0 0 1 0 14"/>',
 power:'<path d="M12 2v10M6 5a9 9 0 1 0 12 0"/>',
 signal:'<path d="M2 20v-3m6 3v-6m6 6V9m6 11V4" stroke-width="4"/>',
 backward:'<path d="m12 4-10 8 10 8Zm10 0-10 8 10 8Z"/>',
 play:'<path d="m5 3 16 9-16 9Z"/>',
 forward:'<path d="m2 4 10 8-10 8Zm10 0 10 8-10 8Z"/>',
 quiet:'<path d="m5 3 14 18M6 10v4m4-8v2m0 9v2m4-16v2m0 7v2m4-7v2m0 9v2"/><circle cx="4" cy="18" r="1"/><circle cx="20" cy="3" r="1"/>'
};
function icon(name){return `<svg viewBox="0 0 24 24" aria-hidden="true">${paths[name]||paths.panel}</svg>`;}
const $=s=>document.querySelector(s),phone=$('#phone'),host=$('#modules');
$('#close').innerHTML=icon('power');$('#carrier').innerHTML=icon('signal')+' WIN '+icon('wifi');
$('.right-status').innerHTML='<span style="font-size:12px">◴</span>'+icon('moon')+' 43 % <span class="battery"><i></i></span>';
const rects=[];
function module({x,y,w=70,h=70,r=35,cls='',label='',html='',tag='button',tint='',active=''}){
 const e=document.createElement(tag);e.className='module '+cls;e.style.cssText=`left:${x}px;top:${y}px;width:${w}px;height:${h}px;border-radius:${r}px;--tint:${tint||'transparent'};--active:${active||'#fff'}`;
 if(label)e.setAttribute('aria-label',label);e.innerHTML=html;host.appendChild(e);rects.push([x,y,w,h,r]);return e;
}
function toggle(e){e.setAttribute('aria-pressed','false');e.addEventListener('click',()=>{const on=e.getAttribute('aria-pressed')!=='true';e.setAttribute('aria-pressed',String(on));e.dataset.active=String(on);});}
const connect=module({x:46,y:156,w:154,h:154,r:30,tag:'div',cls:'group connect',label:'Связь'});
for(const [name,label,on] of [['airplane','Авиарежим',true],['airdrop','AirDrop',false],['wifi','Wi-Fi',true],['cellular','Сотовая связь',false],['bluetooth','Bluetooth',true],['link','Режим модема',false],['globe','Сеть',false]]){
 const b=document.createElement('button');b.innerHTML=icon(name);b.className=name+(['cellular','bluetooth','link','globe'].includes(name)?' small':'');b.setAttribute('aria-label',label);toggle(b);b.setAttribute('aria-pressed',String(on));connect.appendChild(b);
}
const media=module({x:214,y:156,w:154,h:154,r:30,tag:'div',cls:'group media',label:'Медиаплеер',html:`<div class="art"></div><button class="airplay" aria-label="AirPlay">${icon('airplay')}</button><p>Ничего не воспроизводится</p><div class="transport"><button aria-label="Предыдущий трек">${icon('backward')}</button><button aria-label="Воспроизвести">${icon('play')}</button><button aria-label="Следующий трек">${icon('forward')}</button></div>`});
function circle(x,y,name,label,tint,active){const e=module({x,y,label,tint,active,html:`<span class="icon">${icon(name)}</span>`});toggle(e);return e;}
const lock=circle(46,325,'lock','Блокировка ориентации','#fff','#ff6376');lock.click();circle(130,325,'mirror','Повтор экрана');
circle(46,409,'flashlight','Фонарик');circle(130,409,'camera','Камера');
function slider(x,y,name,label,value,color,h=154){
 const e=module({x,y,h,r:26,tag:'div',cls:'slider '+(name==='text'?'textsize':''),label,active:color,html:`<div class="fill"></div><span class="icon">${name==='text'?'Aᴀ':icon(name)}</span><input type="range" min="0" max="100" value="${value}" aria-label="${label}">`});
 const input=e.querySelector('input');const change=()=>e.style.setProperty('--value',input.value+'%');input.addEventListener('input',change);change();return e;
}
slider(214,325,'sun','Яркость',27,'#edc52f');slider(298,325,'volume','Громкость',32,'#2ba5d0');
const focus=module({x:46,y:493,w:154,h:70,r:26,cls:'focus',label:'Не беспокоить',html:`<span class="icon">${icon('moon')}</span><span class="text">Не беспокоить<small>Вкл.</small></span>`});toggle(focus);focus.setAttribute('aria-pressed','true');focus.addEventListener('click',()=>focus.querySelector('small').textContent=focus.getAttribute('aria-pressed')==='true'?'Вкл.':'Выкл.');
const battery=circle(214,493,'battery','Энергосбережение','#fff','#e8ac00');battery.click();circle(298,493,'record','Запись экрана');
circle(46,577,'quiet','Распознавание музыки');slider(130,577,'text','Размер текста',50,'#1389ef');circle(214,577,'qr','Сканер кодов');circle(298,577,'panel','Оформление');
circle(46,661,'sparkle','Быстрое действие');
const shortcut=module({x:214,y:661,w:154,r:26,cls:'shortcut',label:'Команда Wi-Fi',html:`<span class="icon">${icon('layers')}</span><span>Вкл./выкл.<br>Wi-Fi</span>`});toggle(shortcut);circle(46,745,'airplane','Дополнительная команда');
const defaults={mode:'liquid',lens:100,opacity:94,shine:78,profile:'balanced',background:'spectrum',texture:true,light:[-80,80]};
let state={...defaults};
try{const saved=JSON.parse(localStorage.getItem('liquidcc-v3'));for(const key of ['lens','opacity','shine'])if(Number.isFinite(saved?.[key]))state[key]=Math.max(key==='opacity'?35:0,Math.min(key==='opacity'?95:100,saved[key]));if(['eco','balanced','ultra'].includes(saved?.profile))state.profile=saved.profile;}catch{}
let renderer,error='';try{renderer=new GlassRenderer($('#scene'),rects);renderer.background(state.background);}catch(e){error=e.message;phone.classList.add('fallback');}
let queued=false,draws=0;
function render(){queued=false;if(document.hidden||phone.classList.contains('closed'))return;renderer?.draw(state);draws++;}
function requestRender(){if(!queued){queued=true;requestAnimationFrame(render);}}
function update(){
 phone.classList.toggle('light',state.background==='light');
 phone.classList.toggle('blur-mode',state.mode==='blur');phone.classList.toggle('fallback',!renderer||!state.texture);
 $('#liquid').setAttribute('aria-pressed',String(state.mode==='liquid'));$('#blur').setAttribute('aria-pressed',String(state.mode==='blur'));
 for(const name of ['lens','opacity','shine']){$('#'+name).value=state[name];$('#'+name+'Value').value=state[name]+'%';}
 $('#profile').value=state.profile;$('#background').value=state.background;$('#texture').checked=state.texture;
 $('#status').textContent=error?'Упрощённый материал · '+error:!state.texture?'Без фоновой текстуры · преломление отключено':state.mode==='blur'?'Обычный blur · без линзы и краевого отражения':state.profile==='eco'?'Eco · блики, без преломления':(state.profile==='ultra'?'Ultra · линза и лёгкое разделение цвета':'Balanced · преломление и краевой свет');
 try{localStorage.setItem('liquidcc-v3',JSON.stringify(state));}catch{}
 requestRender();
}
for(const name of ['lens','opacity','shine'])$('#'+name).addEventListener('input',e=>{state[name]=Number(e.target.value);update();});
for(const mode of ['liquid','blur'])$('#'+mode).addEventListener('click',()=>{state.mode=mode;update();});
$('#profile').addEventListener('change',e=>{state.profile=e.target.value;update();});
$('#background').addEventListener('change',e=>{state.background=e.target.value;renderer?.background(state.background);update();});
$('#texture').addEventListener('change',e=>{state.texture=e.target.checked;update();});
$('#reset').addEventListener('click',()=>{state={...defaults};renderer?.background(state.background);update();});
const reduced=matchMedia('(prefers-reduced-motion: reduce)');
phone.addEventListener('pointermove',e=>{if(reduced.matches||state.profile==='eco')return;const b=phone.getBoundingClientRect();state.light=[(e.clientX-b.left)/b.width*414,(e.clientY-b.top)/b.height*896];requestRender();});
phone.addEventListener('pointerleave',()=>{state.light=defaults.light;requestRender();});
$('#close').addEventListener('click',()=>{phone.classList.add('closed');$('#open').hidden=false;});
$('#open').addEventListener('click',()=>{phone.classList.remove('closed');$('#open').hidden=true;requestRender();});
document.addEventListener('visibilitychange',()=>{if(!document.hidden)requestRender();});
if(renderer)renderer.onLost=()=>{error='Контекст WebGL потерян';renderer=null;update();};
// Read-only diagnostics for the local test runner; never controls the phone.
window.LiquidCCLab={get state(){return structuredClone(state);},get draws(){return draws;},get error(){return error;},get rects(){return structuredClone(rects);}};
update();
