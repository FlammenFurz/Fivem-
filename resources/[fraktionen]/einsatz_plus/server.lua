-- Eisenach RP v15 Einsatz Plus: Feuerwehr/Rettung: Brandherde, Wasserstellen, Triage, Patientenakte, Einsatzplan
-- Alles SQL, serverseitig geprueft, 100% Selfmade, kein echtes Geld/Krypto.
local TITLE = 'Einsatz Plus Eisenach RP'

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

local function isRescue(src) local j=jobOf(src); return (j=='ambulance' or j=='feuerwehr') and onDuty(src) end
RegisterCommand('feuerwehrplus',function(src)
 if jobOf(src)~='feuerwehr' or not onDuty(src) then notify(src,'Nur Feuerwehr im Dienst.','error') return end
 local fires=MySQL.scalar.await("SELECT COUNT(*) FROM rp_fire_incidents WHERE status='aktiv'") or 0
 notify(src,'Aktive Brandherde: '..fires..' | /brandherd melden|liste|loeschen ID | /wasserstelle liste | /einsatzplan')
end,false)
RegisterCommand('rettungplus',function(src)
 if jobOf(src)~='ambulance' or not onDuty(src) then notify(src,'Nur Rettungsdienst im Dienst.','error') return end
 local open=MySQL.scalar.await("SELECT COUNT(*) FROM rp_triage WHERE status='offen'") or 0
 notify(src,'Offene Triage: '..open..' | /triage ID 1-4 | /patientenakte NAME | /krankenhaus ID | /einsatzplan')
end,false)
RegisterCommand('brandherd',function(src,args)
 local x,y,z=coords(src)
 if args[1]=='melden' then table.remove(args,1); local id=MySQL.insert.await('INSERT INTO rp_fire_incidents (label,x,y,z,reported_by) VALUES (?,?,?,?,?)',{table.concat(args,' ')~='' and table.concat(args,' ') or 'Brandmeldung',x,y,z,cid(src)})
  TriggerEvent('feuerwehr:dispatchAlarm',{agency='feuerwehr',cityKey='eisenach',description='Feuer Brandherd gemeldet: '..table.concat(args,' '),x=x,y=y,z=z,source='brandherd'}); notify(src,'Brandherd #'..id..' gemeldet, Feuerwehr alarmiert.','success'); return end
 if jobOf(src)~='feuerwehr' or not onDuty(src) then notify(src,'Nur Feuerwehr im Dienst.','error') return end
 if args[1]=='loeschen' and args[2] then local changed=MySQL.update.await("UPDATE rp_fire_incidents SET status='geloescht',closed_at=CURRENT_TIMESTAMP,closed_by=? WHERE id=? AND status='aktiv'",{cid(src),tonumber(args[2])})
  if changed and changed>0 then credit(src,setting('fire_incident_bonus',150),'Brand geloesch'); notify(src,'Brand geloesch, Bonus gutgeschrieben.','success') else notify(src,'Nicht aktiv gefunden.','error') end; return end
 local rows=MySQL.query.await("SELECT * FROM rp_fire_incidents WHERE status='aktiv' ORDER BY id DESC LIMIT 8") or {}
 for _,r in ipairs(rows) do notify(src,('#%d %s (%.0f, %.0f) /brandherd loeschen %d'):format(r.id,r.label,r.x,r.y,r.id)); TriggerClientEvent('einsatz_plus:waypoint',src,r.x,r.y) end
end,false)
RegisterCommand('wasserstelle',function(src)
 local rows=MySQL.query.await('SELECT * FROM rp_water_points WHERE active=1 ORDER BY city_name,label') or {}; local x,y=coords(src); local best,bd
 for _,r in ipairs(rows) do local d=math.sqrt((x-r.x)^2+(y-r.y)^2); notify(src,('%s (%s) ca. %d m'):format(r.label,r.city_name,math.floor(d))); if not bd or d<bd then best,bd=r,d end end
 if best then TriggerClientEvent('einsatz_plus:waypoint',src,best.x,best.y); notify(src,'Naechste Wasserstelle markiert: '..best.label,'success') end
end,false)
RegisterCommand('triage',function(src,args)
 if jobOf(src)~='ambulance' or not onDuty(src) then notify(src,'Nur Rettungsdienst im Dienst.','error') return end
 local target=tonumber(args[1]) or 0; local tc=cid(target); local prio=math.max(1,math.min(4,tonumber(args[2]) or 2))
 if not tc then notify(src,'/triage ID 1-4 (1=lebensbedrohlich)','error') return end
 local id=MySQL.insert.await('INSERT INTO rp_triage (patient_citizenid,medic_citizenid,priority) VALUES (?,?,?)',{tc,cid(src),prio})
 notify(src,('Triage #%d: %s Prioritaet %d'):format(id,charName(tc),prio),'success'); notify(target,'Triage eingestuft: Prioritaet '..prio,'warning')
end,false)
RegisterCommand('patientenakte',function(src,args)
 if not isRescue(src) then notify(src,'Nur Rettung/Feuerwehr im Dienst.','error') return end
 local q='%'..(args[1] or '')..'%'; local r=MySQL.single.await('SELECT * FROM rp_characters WHERE firstname LIKE ? OR lastname LIKE ? LIMIT 1',{q,q}); if not r then notify(src,'Nicht gefunden.','error') return end
 local rows=MySQL.query.await('SELECT diagnosis,treatment,created_at FROM rp_medical_records WHERE patient_citizenid=? ORDER BY id DESC LIMIT 5',{r.citizenid}) or {}
 notify(src,'Patientenakte '..r.firstname..' '..r.lastname..': '..#rows..' Eintraege')
 for _,m in ipairs(rows) do notify(src,tostring(m.created_at)..' '..m.diagnosis..' -> '..m.treatment) end
end,false)
RegisterCommand('krankenhaus',function(src,args)
 if jobOf(src)~='ambulance' or not onDuty(src) then notify(src,'Nur Rettungsdienst im Dienst.','error') return end
 local target=tonumber(args[1]) or src; local tc=cid(target); if not tc then notify(src,'/krankenhaus ID','error') return end
 MySQL.insert.await('INSERT INTO rp_medical_records (patient_citizenid,medic_citizenid,diagnosis,treatment) VALUES (?,?,?,?)',{tc,cid(src),'Transport','St. Georg Klinikum Eisenach'})
 MySQL.update.await("UPDATE rp_triage SET status='transport' WHERE patient_citizenid=? AND status='offen'",{tc})
 credit(src,setting('medical_transport_bonus',120),'Krankentransport'); notify(src,charName(tc)..' ins Klinikum transportiert, Bonus erhalten.','success'); notify(target,'Du wurdest ins St. Georg Klinikum gebracht.','inform')
end,false)
RegisterCommand('einsatzplan',function(src)
 if not isRescue(src) and jobOf(src)~='police' then notify(src,'Nur Einsatzkraefte im Dienst.','error') return end
 local calls=MySQL.query.await("SELECT id,agency,priority,description,city_name FROM rp_dispatch_calls WHERE status IN ('offen','angenommen') ORDER BY priority,created_at LIMIT 8") or {}
 notify(src,'Einsatzplan offen: '..#calls); for _,c in ipairs(calls) do notify(src,('#%d [%s P%d %s] %s'):format(c.id,c.agency,c.priority,c.city_name or 'Eisenach',c.description)) end
end,false)
