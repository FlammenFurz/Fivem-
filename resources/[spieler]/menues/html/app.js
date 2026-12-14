const cats=[['haupt','Hauptmenü'],['job','Job'],['fraktion','Fraktion'],['handy','Handy'],['bank','Bank'],['haus','Haus'],['fahrzeug','Fahrzeug'],['admin','Admin'],['emotes','Emotes'],['inventar','Inventar']];
let items=[],active='haupt',selected=null;
const $=id=>document.getElementById(id);
function renderTabs(){$('tabs').innerHTML=cats.map(([k,n])=>`<button class="tab ${k===active?'active':''}" data-k="${k}">${n}</button>`).join('');
 document.querySelectorAll('.tab').forEach(b=>b.onclick=()=>{active=b.dataset.k;selected=null;render()});
 $('subtitle').textContent=(cats.find(c=>c[0]===active)||[])[1]||'';}
function render(){renderTabs();const list=items.filter(i=>i.category===active);
 $('cards').innerHTML=list.map((i,idx)=>`<div class="card ${selected===i?'selected':''}" data-i="${idx}"><div class="icon">${(i.icon||i.title[0]||'E')}</div><div><h2>${i.title}</h2><p>${i.subtitle||''}</p></div></div>`).join('')||'<p>Keine Einträge.</p>';
 document.querySelectorAll('.card').forEach((el,idx)=>{el.onclick=()=>{selected=list[idx];render()};el.ondblclick=()=>choose()});}
function choose(){if(selected)fetch(`https://${GetParentResourceName()}/select`,{method:'POST',body:JSON.stringify({command:selected.command})});}
$('primary').onclick=choose;
$('close').onclick=()=>fetch(`https://${GetParentResourceName()}/close`,{method:'POST',body:'{}'});
document.addEventListener('keydown',e=>{if(e.key==='Escape')$('close').click();if(e.key==='Enter')choose()});
window.addEventListener('message',e=>{const d=e.data;
 if(d.action==='open'){$('app').classList.remove('hidden');active=d.category||'haupt';render()}
 if(d.action==='close')$('app').classList.add('hidden');
 if(d.action==='data'){items=d.items||[];(d.theme||[]).forEach(t=>document.documentElement.style.setProperty('--'+t.setting_key,t.setting_value));render()}});
