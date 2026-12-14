-- Eisenach RP v15 Fahrzeuge Plus: Autovermietung, Leasing, Fahrzeugversicherung, Kilometerstand, Abschlepp-Auktion
-- Alles SQL, serverseitig geprueft, 100% Selfmade, kein echtes Geld/Krypto.
local TITLE = 'Fahrzeuge Plus Eisenach RP'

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

RegisterCommand('fahrzeugplus',function(src) notify(src,'Fahrzeuge Plus: /autovermietung | /leasing KENNZEICHEN | /fahrzeugversicherung KENNZEICHEN | /kilometerstand | /abschleppauktion') end,false)
RegisterCommand('autovermietung',function(src,args)
 local c=cid(src)
 if args[1]=='mieten' and args[2] then local row=MySQL.single.await('SELECT * FROM rp_rental_catalog WHERE model=? AND active=1',{args[2]})
  if not row then notify(src,'Modell nicht im Verleih. /autovermietung','error') return end
  if not debit(src,row.price_day,'Autovermietung '..row.label) then notify(src,'Nicht genug Guthaben.','error') return end
  local plate='MIET'..math.random(100,999); MySQL.insert.await('INSERT INTO rp_vehicle_rentals (citizenid,model,plate,price_day,until_at) VALUES (?,?,?,?,DATE_ADD(NOW(),INTERVAL 1 DAY))',{c,row.model,plate,row.price_day})
  TriggerClientEvent('fahrzeuge_plus:spawnRental',src,row.model,plate); notify(src,('Mietwagen %s Kennzeichen %s fuer 24 Std.'):format(row.label,plate),'success'); return end
 local rows=MySQL.query.await('SELECT * FROM rp_rental_catalog WHERE active=1 ORDER BY price_day') or {}
 notify(src,'Autovermietung Eisenach:'); for _,r in ipairs(rows) do notify(src,('%s (%s): %s EUR/Tag | /autovermietung mieten %s'):format(r.label,r.model,r.price_day,r.model)) end
end,false)
RegisterCommand('leasing',function(src,args)
 local c=cid(src); local plate=args[1]
 if plate then local veh=MySQL.single.await('SELECT * FROM rp_player_vehicles WHERE citizenid=? AND plate=?',{c,plate})
  if not veh then notify(src,'Fahrzeug nicht deins.','error') return end
  local rate=math.max(100,math.floor(setting('leasing_rate_default',350)))
  MySQL.query.await('INSERT INTO rp_vehicle_leasing (citizenid,plate,monthly_rate) VALUES (?,?,?) ON DUPLICATE KEY UPDATE monthly_rate=VALUES(monthly_rate),active=1',{c,plate,rate})
  notify(src,('Leasing %s: %d EUR/Monat, Restwert-Schutz aktiv.'):format(plate,rate),'success'); return end
 local rows=MySQL.query.await('SELECT plate,monthly_rate FROM rp_vehicle_leasing WHERE citizenid=? AND active=1',{c}) or {}
 notify(src,'Leasing-Vertraege: '..#rows); for _,r in ipairs(rows) do notify(src,r.plate..': '..r.monthly_rate..' EUR/Monat') end; notify(src,'/leasing KENNZEICHEN')
end,false)
RegisterCommand('fahrzeugversicherung',function(src,args)
 local c=cid(src); local plate=args[1]; if not plate then notify(src,'/fahrzeugversicherung KENNZEICHEN','error') return end
 local veh=MySQL.single.await('SELECT * FROM rp_player_vehicles WHERE citizenid=? AND plate=?',{c,plate}); if not veh then notify(src,'Fahrzeug nicht deins.','error') return end
 local premium=math.floor(setting('vehicle_insurance_premium',90))
 if debit(src,premium,'Fahrzeugversicherung '..plate) then MySQL.query.await('INSERT INTO rp_vehicle_insurance (citizenid,plate,premium,active_until) VALUES (?,?,?,DATE_ADD(NOW(),INTERVAL 30 DAY)) ON DUPLICATE KEY UPDATE premium=VALUES(premium),active_until=VALUES(active_until)',{c,plate,premium})
  notify(src,'Fahrzeugversicherung '..plate..' aktiv, '..premium..' EUR.','success') else notify(src,'Nicht genug Guthaben.','error') end
end,false)
RegisterCommand('kilometerstand',function(src)
 local rows=MySQL.query.await('SELECT v.plate,v.model,COALESCE(m.km,0) AS km FROM rp_player_vehicles v LEFT JOIN rp_vehicle_mileage m ON m.plate=v.plate WHERE v.citizenid=?',{cid(src)}) or {}
 notify(src,'Deine Fahrzeuge: '..#rows); for _,r in ipairs(rows) do notify(src,('%s %s: %s km'):format(r.plate,r.model,r.km)) end
end,false)
RegisterCommand('abschleppauktion',function(src,args)
 local rows=MySQL.query.await("SELECT * FROM rp_impound_auctions WHERE status='offen' ORDER BY ends_at LIMIT 8") or {}
 notify(src,'Abschlepphof-Auktionen: '..#rows); for _,r in ipairs(rows) do notify(src,('#%d %s %s ab %s EUR, Ende %s'):format(r.id,r.model,r.plate,r.min_bid,tostring(r.ends_at))) end
 if #rows==0 then notify(src,'Aktuell keine Fahrzeuge zur Versteigerung.') end
end,false)
