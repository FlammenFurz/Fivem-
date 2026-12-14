let cats=[['haupt','Hauptmenü']],items=[],favorites=new Set(),history=[],active='haupt',selected=null,query='';
const $=id=>document.getElementById(id);
const esc=s=>String(s??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
function byKey(k){return items.find(i=>i.menu_key===k)}
function currentList(){
  let list;
  if(query){const q=query.toLowerCase();list=items.filter(i=>(i.title+' '+i.subtitle+' '+i.command+' '+i.category).toLowerCase().includes(q));}
  else if(active==='favoriten'){list=[...favorites].map(byKey).filter(Boolean);}
  else if(active==='verlauf'){list=history.map(h=>byKey(h.menu_key)).filter(Boolean);}
  else{list=items.filter(i=>i.category===active);}
  const seen=new Set();return list.filter(i=>!seen.has(i.menu_key)&&seen.add(i.menu_key));
}
function renderTabs(){$('tabs').innerHTML=cats.map(([k,n])=>`<button class="tab ${k===active&&!query?'active':''}" data-k="${esc(k)}">${esc(n)}</button>`).join('');
 document.querySelectorAll('.tab').forEach(b=>b.onclick=()=>{active=b.dataset.k;query='';$('search').value='';selected=null;render()});
 $('subtitle').textContent=query?('Suche: '+query):((cats.find(c=>c[0]===active)||[])[1]||'Hauptmenü');}
function render(){renderTabs();const list=currentList();
 $('cards').innerHTML=list.map((i,idx)=>`<div class="card ${selected===i?'selected':''}" data-i="${idx}">
   <div class="icon">${esc(i.icon||i.title[0]||'E')}</div>
   <div><h2>${esc(i.title)}</h2><p>${esc(i.subtitle||'')}</p><span class="cmd">/${esc(i.command)}</span></div>
   <button class="star ${favorites.has(i.menu_key)?'on':''}" data-fav="${idx}" title="Favorit">★</button></div>`).join('')
  ||'<p class="empty">Keine Einträge. Suche anpassen oder ★ bei einer Funktion setzen.</p>';
 document.querySelectorAll('.card').forEach((el,idx)=>{el.onclick=e=>{if(e.target.dataset.fav!==undefined)return;selected=list[idx];render()};
  el.ondblclick=()=>choose()});
 document.querySelectorAll('.star').forEach(b=>b.onclick=async e=>{e.stopPropagation();const it=list[+b.dataset.fav];
  const r=await fetch(`https://${GetParentResourceName()}/favorite`,{method:'POST',body:JSON.stringify({menu_key:it.menu_key})}).then(x=>x.json()).catch(()=>({}));
  if(r.favorite)favorites.add(it.menu_key);else favorites.delete(it.menu_key);render()});}
function choose(){if(selected)fetch(`https://${GetParentResourceName()}/select`,{method:'POST',
 body:JSON.stringify({command:selected.command,menu_key:selected.menu_key})});}
$('primary').onclick=choose;
$('close').onclick=()=>fetch(`https://${GetParentResourceName()}/close`,{method:'POST',body:'{}'});
$('search').addEventListener('input',e=>{query=e.target.value.trim();selected=null;render()});
document.addEventListener('keydown',e=>{
 if(e.key==='Escape')$('close').click();
 if(e.key==='Enter'&&document.activeElement!==$('search'))choose();
 if(e.key==='Enter'&&document.activeElement===$('search')){const l=currentList();if(l.length){selected=l[0];choose()}}
 const list=currentList();let idx=selected?list.indexOf(selected):-1;
 if(e.key==='ArrowDown'||e.key==='ArrowRight'){idx=Math.min(list.length-1,idx+1);selected=list[idx];render();e.preventDefault()}
 if(e.key==='ArrowUp'||e.key==='ArrowLeft'){idx=Math.max(0,idx-1);selected=list[idx];render();e.preventDefault()}});
window.addEventListener('message',e=>{const d=e.data;
 if(d.action==='open'){$('app').classList.remove('hidden');active=d.category||'haupt';query=d.search||'';$('search').value=query;selected=null;render();$('search').focus()}
 if(d.action==='close')$('app').classList.add('hidden');
 if(d.action==='data'&&d.data){items=d.data.items||[];
  if(d.data.categories&&d.data.categories.length)cats=d.data.categories.map(c=>[c.category,c.label]);
  favorites=new Set((d.data.favorites||[]).map(f=>f.menu_key));history=d.data.history||[];
  (d.data.theme||[]).forEach(t=>document.documentElement.style.setProperty('--'+t.setting_key,t.setting_value));render()}});
