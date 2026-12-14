-- Eisenach RP v15 Crime Plus: Heist-Plaene/Bauplaene, Territoriumskrieg, Hehler Plus, Fluchtplan, Gangsteuer
-- Alles SQL, serverseitig geprueft, 100% Selfmade, kein echtes Geld/Krypto.
local TITLE = 'Crime Plus Eisenach RP'

local function cid(src) local ok,p=pcall(function() return exports.qbx_core:GetPlayer(src) end); if ok and p and p.PlayerData then return p.PlayerData.citizenid end; return nil end
local function jobOf(src) local ok,p=pcall(function() return exports.qbx_core:GetPlayer(src) end); if ok and p and p.PlayerData and p.PlayerData.job then return p.PlayerData.job.name, tonumber(p.PlayerData.job.grade and p.PlayerData.job.grade.level) or 0 end; return 'arbeitslos',0 end
local function notify(src,msg,typ) TriggerClientEvent('ox_lib:notify',src,{title=TITLE,description=msg,type=typ or 'inform'}) end
local function setting(key,fb) local ok,v=pcall(function() return exports.datenbank:GetSetting(key) end); local n=ok and tonumber(v) or nil; return n or fb end
local function onDuty(src,job) local c=cid(src); if not c then return false end; local j=jobOf(src); if job and j~=job then return false end; local r=MySQL.single.await('SELECT on_duty FROM rp_player_jobs WHERE citizenid=? AND job=?',{c,j}); return r and tonumber(r.on_duty)==1 end
local function isAce(src,ace) return src==0 or IsPlayerAceAllowed(src,ace) end
local function debit(src,amount,reason)
  local c=cid(src); amount=math.floor(tonumber(amount) or 0); if not c or amount<=0 then return false end
  local changed=MySQL.update.await('UPDATE rp_accounts SET balance=balance-? WHERE citizenid=? AND balance>=?',{amount,c,amount})
  if changed and changed>0 then local bal=MySQL.scalar.await('SELECT balance FROM rp_accounts WHERE citizenid=?',{c}); MySQL.insert.await('INSERT INTO rp_transactions (citizenid,type,amount,balance_after,reason) VALUES (?,?,?,?,?)',{c,'ausgabe',-amount,bal or 0,reason or TITLE}); return true end; return false end
local function credit(src,amount,reason)
  local c=cid(src); amount=math.floor(tonumber(amount) or 0); if not c or amount<=0 then return false end
  MySQL.update.await('UPDATE rp_accounts SET balance=balance+? WHERE citizenid=?',{amount,c})
  local bal=MySQL.scalar.await('SELECT balance FROM rp_accounts WHERE citizenid=?',{c}); MySQL.insert.await('INSERT INTO rp_transactions (citizenid,type,amount,balance_after,reason) VALUES (?,?,?,?,?)',{c,'einnahme',amount,bal or 0,reason or TITLE}); return true end
local function balance(src) local c=cid(src); if not c then return 0 end; return tonumber(MySQL.scalar.await('SELECT balance FROM rp_accounts WHERE citizenid=?',{c})) or 0 end
local function charName(c) local r=c and MySQL.single.await('SELECT firstname,lastname FROM rp_characters WHERE citizenid=?',{c}); if r then return (r.firstname or '?')..' '..(r.lastname or '') end; return c or '?' end
local function coords(src) local ped=GetPlayerPed(src); if ped==0 then return 0.0,0.0,0.0 end; local v=GetEntityCoords(ped); return v.x,v.y,v.z end

RegisterCommand('heistplan',function(src,args)
 local c=cid(src)
 if args[1]=='neu' and args[2] then local bp=MySQL.single.await('SELECT * FROM rp_heist_blueprints WHERE blueprint_key=? AND active=1',{args[2]})
  if not bp then notify(src,'Bauplan unbekannt. /bauplan','error') return end
  local id=MySQL.insert.await('INSERT INTO rp_heist_plans (leader_citizenid,blueprint_key) VALUES (?,?)',{c,args[2]})
  notify(src,('Heist-Plan #%d %s: Team %d, Mindest-Polizei %d, Beute ca. %s EUR. /heistplan bereit %d'):format(id,bp.label,bp.team_size,bp.min_police,bp.loot,id),'success'); return end
 if args[1]=='bereit' and args[2] then local row=MySQL.single.await("SELECT * FROM rp_heist_plans WHERE id=? AND leader_citizenid=? AND status='planung'",{tonumber(args[2]),c})
  if not row then notify(src,'Kein eigener Plan in Planung.','error') return end
  MySQL.update.await("UPDATE rp_heist_plans SET status='bereit' WHERE id=?",{row.id}); notify(src,'Heist bereit. Start ueber /aktivitaet am Ort, NPC-Zeugen rufen Polizei.','warning'); return end
 local rows=MySQL.query.await('SELECT * FROM rp_heist_plans WHERE leader_citizenid=? ORDER BY id DESC LIMIT 5',{c}) or {}
 notify(src,'Deine Heist-Plaene: '..#rows); for _,r in ipairs(rows) do notify(src,('#%d %s: %s'):format(r.id,r.blueprint_key,r.status)) end; notify(src,'/heistplan neu BAUPLAN')
end,false)
RegisterCommand('bauplan',function(src)
 local rows=MySQL.query.await('SELECT * FROM rp_heist_blueprints WHERE active=1 ORDER BY loot') or {}
 notify(src,'Heist-Bauplaene (nur Spielgeld, Polizei/NPC-Zeugen aktiv):')
 for _,r in ipairs(rows) do notify(src,('%s %s: Team %d, Polizei mind. %d, Beute ca. %s EUR | /heistplan neu %s'):format(r.blueprint_key,r.label,r.team_size,r.min_police,r.loot,r.blueprint_key)) end
end,false)
RegisterCommand('territoriumskrieg',function(src,args)
 local c=cid(src); local member=MySQL.single.await('SELECT gang_id,grade FROM rp_gang_members WHERE citizenid=?',{c})
 if not member then notify(src,'Nur Gang-Mitglieder. /gang','error') return end
 if args[1]=='erklaeren' and args[2] then local id=MySQL.insert.await('INSERT INTO rp_territory_wars (attacker_gang,territory) VALUES (?,?)',{member.gang_id,args[2]})
  notify(src,'Territoriumskrieg #'..id..' um '..args[2]..' erklaert. Polizei kann eingreifen.','warning'); return end
 local rows=MySQL.query.await("SELECT * FROM rp_territory_wars WHERE status='aktiv' ORDER BY id DESC LIMIT 8") or {}
 notify(src,'Aktive Kriege: '..#rows); for _,r in ipairs(rows) do notify(src,('#%d Gang %s um %s'):format(r.id,r.attacker_gang,r.territory)) end
 notify(src,'/territoriumskrieg erklaeren GEBIET')
end,false)
RegisterCommand('hehlerplus',function(src,args)
 local c=cid(src); local item=args[1]; local amount=math.max(1,math.floor(tonumber(args[2]) or 1))
 if not item then notify(src,'/hehlerplus ITEM ANZAHL (markierte Ware, Abschlag, Risiko)','error') return end
 local inv=MySQL.single.await('SELECT amount FROM rp_inventory_extra WHERE citizenid=? AND item=?',{c,item})
 if not inv or tonumber(inv.amount)<amount then notify(src,'Item nicht genug vorhanden.','error') return end
 local def=MySQL.single.await('SELECT sell_price FROM rp_items WHERE item_key=?',{item}); local price=math.floor((tonumber(def and def.sell_price) or 50)*amount*setting('fence_factor',0.6))
 MySQL.update.await('UPDATE rp_inventory_extra SET amount=amount-? WHERE citizenid=? AND item=? AND amount>=?',{amount,c,item,amount})
 credit(src,price,'Hehler Verkauf'); MySQL.insert.await('INSERT INTO rp_fence_sales (citizenid,item_key,amount,price) VALUES (?,?,?,?)',{c,item,amount,price})
 notify(src,('Verkauft: %s x%d fuer %d EUR (Hehler-Abschlag).'):format(item,amount,price),'success')
end,false)
RegisterCommand('fluchtplan',function(src,args)
 local c=cid(src); table.remove(args,0)
 if args[1]=='setzen' then local x,y,z=coords(src); MySQL.query.await('INSERT INTO rp_escape_plans (citizenid,x,y,z,label) VALUES (?,?,?,?,?) ON DUPLICATE KEY UPDATE x=VALUES(x),y=VALUES(y),z=VALUES(z),label=VALUES(label)',{c,x,y,z,table.concat(args,' ',2)})
  notify(src,'Fluchtpunkt gesetzt. /fluchtplan zeigt Wegpunkt.','success'); return end
 local row=MySQL.single.await('SELECT * FROM rp_escape_plans WHERE citizenid=?',{c})
 if row then TriggerClientEvent('crime_plus:waypoint',src,row.x,row.y); notify(src,'Fluchtpunkt markiert: '..(row.label or ''),'warning') else notify(src,'Kein Fluchtplan. /fluchtplan setzen LABEL','error') end
end,false)
RegisterCommand('gangsteuer',function(src)
 local member=MySQL.single.await('SELECT gang_id FROM rp_gang_members WHERE citizenid=?',{cid(src)})
 if not member then notify(src,'Nur Gang-Mitglieder.','error') return end
 local total=MySQL.scalar.await('SELECT COALESCE(SUM(amount),0) FROM rp_gang_transactions WHERE gang_id=? AND amount>0 AND created_at>=DATE_SUB(NOW(),INTERVAL 30 DAY)',{member.gang_id}) or 0
 notify(src,('Gang-Einnahmen 30 Tage: %s EUR, Schutzgeld-Steuer %s%% nur Spielgeld.'):format(total,setting('gang_tax_pct',5)))
end,false)
