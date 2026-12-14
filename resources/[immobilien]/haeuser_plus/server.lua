-- Eisenach RP v15 Haeuser Plus: Vermietung, Mitbewohner, Ausbau, Gebaeudeversicherung, Zwangsversteigerung
-- Alles SQL, serverseitig geprueft, 100% Selfmade, kein echtes Geld/Krypto.
local TITLE = 'Haeuser Plus Eisenach RP'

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

local function myHouse(src,id) local c=cid(src); if id then return MySQL.single.await('SELECT * FROM rp_houses WHERE id=? AND owner_citizenid=?',{id,c}) end; return MySQL.single.await('SELECT * FROM rp_houses WHERE owner_citizenid=? ORDER BY id LIMIT 1',{c}) end
RegisterCommand('hausplus',function(src) local h=myHouse(src); notify(src,h and ('Dein Haus #%d %s. /vermieten BETRAG | /mitbewohner ID | /hausausbau garten|garage|sicherheit | /gebaeudeversicherung'):format(h.id,h.address) or 'Kein eigenes Haus. /haeuserliste','inform') end,false)
RegisterCommand('vermieten',function(src,args)
 local h=myHouse(src,tonumber(args[2])); local rent=math.floor(tonumber(args[1]) or 0)
 if not h or rent<=0 then notify(src,'/vermieten BETRAG [HAUSID] - nur Eigentuemer','error') return end
 MySQL.query.await('INSERT INTO rp_house_rentals (house_id,owner_citizenid,rent) VALUES (?,?,?) ON DUPLICATE KEY UPDATE rent=VALUES(rent),active=1',{h.id,cid(src),rent})
 notify(src,('Haus #%d %s fuer %d EUR/Monat zur Miete angeboten.'):format(h.id,h.address,rent),'success')
end,false)
RegisterCommand('mieten',function(src,args)
 local id=tonumber(args[1]); local r=id and MySQL.single.await('SELECT * FROM rp_house_rentals WHERE house_id=? AND active=1 AND tenant_citizenid IS NULL',{id})
 if not r then local rows=MySQL.query.await('SELECT r.house_id,r.rent,h.address FROM rp_house_rentals r JOIN rp_houses h ON h.id=r.house_id WHERE r.active=1 AND r.tenant_citizenid IS NULL LIMIT 8') or {}
  notify(src,'Freie Mietobjekte: '..#rows); for _,x in ipairs(rows) do notify(src,('#%d %s: %s EUR | /mieten %d'):format(x.house_id,x.address,x.rent,x.house_id)) end; return end
 if not debit(src,r.rent,'Miete Haus #'..id) then notify(src,'Nicht genug Guthaben fuer erste Miete.','error') return end
 MySQL.update.await('UPDATE rp_house_rentals SET tenant_citizenid=? WHERE house_id=?',{cid(src),id})
 MySQL.update.await('UPDATE rp_accounts SET balance=balance+? WHERE citizenid=?',{r.rent,r.owner_citizenid})
 notify(src,'Gemietet! Erste Miete bezahlt.','success')
end,false)
RegisterCommand('mitbewohner',function(src,args)
 local h=myHouse(src); local target=tonumber(args[1]) or 0; local tc=cid(target)
 if not h or not tc then notify(src,'/mitbewohner ID (nur Eigentuemer)','error') return end
 MySQL.query.await('INSERT IGNORE INTO rp_house_roommates (house_id,citizenid) VALUES (?,?)',{h.id,tc})
 MySQL.query.await('INSERT IGNORE INTO rp_house_keys (house_id,citizenid) VALUES (?,?)',{h.id,tc})
 notify(src,charName(tc)..' ist Mitbewohner mit Schluessel.','success'); notify(target,'Du bist Mitbewohner in '..h.address,'success')
end,false)
RegisterCommand('hausausbau',function(src,args)
 local h=myHouse(src); local kinds={garten=5000,garage=12000,sicherheit=7500,pool=20000}
 if not h or not kinds[args[1] or ''] then notify(src,'/hausausbau garten|garage|sicherheit|pool','error') return end
 local existing=MySQL.single.await('SELECT 1 AS ok FROM rp_house_upgrades WHERE house_id=? AND upgrade_key=?',{h.id,args[1]})
 if existing then notify(src,'Ausbau schon vorhanden.','warning') return end
 if not debit(src,kinds[args[1]],'Hausausbau '..args[1]) then notify(src,'Nicht genug Guthaben: '..kinds[args[1]]..' EUR','error') return end
 MySQL.insert.await('INSERT INTO rp_house_upgrades (house_id,upgrade_key,cost) VALUES (?,?,?)',{h.id,args[1],kinds[args[1]]})
 if args[1]=='garage' then MySQL.update.await('UPDATE rp_houses SET garage=1 WHERE id=?',{h.id}) end
 if args[1]=='sicherheit' then MySQL.update.await('UPDATE rp_houses SET alarm=1 WHERE id=?',{h.id}) end
 notify(src,'Ausbau fertig: '..args[1],'success')
end,false)
RegisterCommand('gebaeudeversicherung',function(src)
 local h=myHouse(src); if not h then notify(src,'Kein eigenes Haus.','error') return end
 local premium=math.max(50,math.floor(tonumber(h.price)*0.002))
 if debit(src,premium,'Gebaeudeversicherung') then MySQL.query.await('INSERT INTO rp_insurances (citizenid,kind,premium,active_until) VALUES (?,?,?,DATE_ADD(NOW(),INTERVAL 30 DAY)) ON DUPLICATE KEY UPDATE premium=VALUES(premium),active_until=VALUES(active_until)',{cid(src),'haus',premium})
  notify(src,'Gebaeudeversicherung aktiv, '..premium..' EUR/Monat.','success') else notify(src,'Nicht genug Guthaben.','error') end
end,false)
RegisterCommand('zwangsversteigerung',function(src)
 local rows=MySQL.query.await("SELECT f.house_id,f.min_bid,h.address FROM rp_foreclosures f JOIN rp_houses h ON h.id=f.house_id WHERE f.status='offen' LIMIT 8") or {}
 notify(src,'Zwangsversteigerungen: '..#rows); for _,r in ipairs(rows) do notify(src,('Haus #%d %s ab %s EUR'):format(r.house_id,r.address,r.min_bid)) end
 if #rows==0 then notify(src,'Aktuell keine. Schulden/Raten nicht zahlen kann dazu fuehren.') end
end,false)
