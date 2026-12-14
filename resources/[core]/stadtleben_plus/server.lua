-- Eisenach RP v15 Stadtleben Plus: Veranstaltungen, Tourismus/Hotel, Gerichtstermine, Anwalt, Fuehrerscheinklassen, Saison
-- Alles SQL, serverseitig geprueft, 100% Selfmade, kein echtes Geld/Krypto.
local TITLE = 'Stadtleben Plus Eisenach RP'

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

RegisterCommand('stadtleben',function(src) notify(src,'Stadtleben: /veranstaltung | /tourismus | /hotel | /gerichtstermin | /anwalt | /fuehrerscheinklassen | /saison') end,false)
RegisterCommand('veranstaltung',function(src,args)
 local c=cid(src)
 if args[1]=='anmelden' and args[2] then MySQL.query.await('INSERT IGNORE INTO rp_event_signups (event_id,citizenid) VALUES (?,?)',{tonumber(args[2]),c}); notify(src,'Angemeldet.','success'); return end
 local rows=MySQL.query.await('SELECT * FROM rp_events WHERE active=1 AND starts_at>=NOW() ORDER BY starts_at LIMIT 8') or {}
 notify(src,'Veranstaltungen Eisenach/Gotha: '..#rows)
 for _,r in ipairs(rows) do notify(src,('#%d %s %s %s | /veranstaltung anmelden %d'):format(r.id,r.title,r.city_name,tostring(r.starts_at),r.id)); TriggerClientEvent('stadtleben_plus:waypoint',src,r.x,r.y) end
end,false)
RegisterCommand('tourismus',function(src)
 local rows=MySQL.query.await("SELECT name,x,y FROM rp_locations WHERE category IN ('sehenswuerdigkeit','tourismus','stadt') AND active=1 LIMIT 8") or {}
 notify(src,'Tourismus Eisenach: Wartburg, Altstadt, Bachhaus, Opel-Werk, Gotha Schloss Friedenstein.')
 for _,r in ipairs(rows) do notify(src,r.name) end
 notify(src,'Hotel: /hotel | Andenken im Shop.')
end,false)
RegisterCommand('hotel',function(src,args)
 local c=cid(src)
 if args[1]=='buchen' and args[2] then local h=MySQL.single.await('SELECT * FROM rp_hotels WHERE hotel_key=? AND active=1',{args[2]})
  if not h then notify(src,'Hotel unbekannt. /hotel','error') return end
  if not debit(src,h.price_night,'Hotel '..h.label) then notify(src,'Nicht genug Guthaben.','error') return end
  MySQL.insert.await('INSERT INTO rp_hotel_bookings (citizenid,hotel_key,price,until_at) VALUES (?,?,?,DATE_ADD(NOW(),INTERVAL 1 DAY))',{c,h.hotel_key,h.price_night})
  TriggerClientEvent('stadtleben_plus:waypoint',src,h.x,h.y); notify(src,'Hotel gebucht: '..h.label..' '..h.price_night..' EUR/Nacht','success'); return end
 local rows=MySQL.query.await('SELECT * FROM rp_hotels WHERE active=1 ORDER BY price_night') or {}
 for _,r in ipairs(rows) do notify(src,('%s %s (%s): %s EUR/Nacht | /hotel buchen %s'):format(r.hotel_key,r.label,r.city_name,r.price_night,r.hotel_key)) end
end,false)
RegisterCommand('gerichtstermin',function(src,args)
 local c=cid(src); local j=jobOf(src)
 if args[1]=='setzen' and args[2] and args[3] then if j~='judge' and not isAce(src,'eisenach.admin') then notify(src,'Nur Richter/Admin.','error') return end
  MySQL.query.await('UPDATE rp_court_cases SET hearing_at=DATE_ADD(NOW(),INTERVAL ? DAY),status=? WHERE id=?',{tonumber(args[3]) or 1,'termin',tonumber(args[2])})
  MySQL.insert.await('INSERT INTO rp_court_calendar (case_id,hearing_at,room) VALUES (?,DATE_ADD(NOW(),INTERVAL ? DAY),?)',{tonumber(args[2]),tonumber(args[3]) or 1,'Saal 1 Amtsgericht Eisenach'})
  notify(src,'Gerichtstermin gesetzt.','success'); return end
 local rows=MySQL.query.await('SELECT id,charge,hearing_at,status FROM rp_court_cases WHERE defendant_citizenid=? OR judge_citizenid=? ORDER BY hearing_at LIMIT 8',{c,c}) or {}
 notify(src,'Deine Gerichtstermine: '..#rows); for _,r in ipairs(rows) do notify(src,('#%d %s %s %s'):format(r.id,r.charge,tostring(r.hearing_at or 'offen'),r.status)) end
 notify(src,'Richter: /gerichtstermin setzen FALLID TAGE')
end,false)
RegisterCommand('anwalt',function(src,args)
 local c=cid(src)
 if args[1]=='nehmen' and args[2] then local row=MySQL.single.await('SELECT * FROM rp_lawyers WHERE lawyer_key=? AND active=1',{args[2]})
  if not row then notify(src,'Anwalt unbekannt. /anwalt','error') return end
  if not debit(src,row.fee,'Anwalt '..row.label) then notify(src,'Nicht genug Guthaben.','error') return end
  MySQL.insert.await('INSERT INTO rp_lawyer_hires (citizenid,lawyer_key,fee) VALUES (?,?,?)',{c,row.lawyer_key,row.fee}); notify(src,'Anwalt beauftragt: '..row.label,'success'); return end
 local rows=MySQL.query.await('SELECT * FROM rp_lawyers WHERE active=1 ORDER BY fee') or {}
 for _,r in ipairs(rows) do notify(src,('%s %s: %s EUR | /anwalt nehmen %s'):format(r.lawyer_key,r.label,r.fee,r.lawyer_key)) end
end,false)
RegisterCommand('fuehrerscheinklassen',function(src,args)
 local c=cid(src)
 if args[1]=='pruefung' and args[2] then local row=MySQL.single.await('SELECT * FROM rp_license_classes WHERE class_key=? AND active=1',{args[2]})
  if not row then notify(src,'Klasse unbekannt.','error') return end
  if not debit(src,row.price,'Fuehrerschein '..row.label) then notify(src,'Nicht genug Guthaben: '..row.price..' EUR','error') return end
  MySQL.query.await('INSERT INTO rp_licenses (citizenid,type,points) VALUES (?,?,0) ON DUPLICATE KEY UPDATE points=points',{c,row.class_key})
  notify(src,'Pruefung bestanden: '..row.label,'success'); return end
 local rows=MySQL.query.await('SELECT * FROM rp_license_classes WHERE active=1 ORDER BY price') or {}
 for _,r in ipairs(rows) do notify(src,('%s %s: %s EUR | /fuehrerscheinklassen pruefung %s'):format(r.class_key,r.label,r.price,r.class_key)) end
end,false)
RegisterCommand('saison',function(src)
 local rows=MySQL.query.await('SELECT * FROM rp_seasons WHERE active=1 ORDER BY starts_at') or {}
 notify(src,'Saison-Events Eisenach RP:')
 for _,r in ipairs(rows) do notify(src,('%s: %s bis %s'):format(r.label,tostring(r.starts_at),tostring(r.ends_at))) end
end,false)
