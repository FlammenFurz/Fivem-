-- Eisenach RP v15 Handy Plus: Gruppenchat, Kalender, Erinnerungen, Lautsprecher, SOS, Kontakt teilen
-- Alles SQL, serverseitig geprueft, 100% Selfmade, kein echtes Geld/Krypto.
local TITLE = 'Handy Plus Eisenach RP'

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

RegisterCommand('handyplus',function(src) notify(src,'Handy Plus: /gruppenchat | /kalender | /erinnerung MIN TEXT | /lautsprecher an|aus | /sos | /kontaktteilen ID') end,false)
RegisterCommand('gruppenchat',function(src,args)
 local c=cid(src)
 if args[1]=='neu' then table.remove(args,1); local name=table.concat(args,' '); if name=='' then name='Gruppe Eisenach' end
  local id=MySQL.insert.await('INSERT INTO rp_phone_groups (name,owner_citizenid) VALUES (?,?)',{name,c})
  MySQL.insert.await('INSERT INTO rp_phone_group_members (group_id,citizenid) VALUES (?,?)',{id,c}); notify(src,'Gruppe #'..id..' '..name..' erstellt.','success'); return end
 if args[1]=='beitreten' and args[2] then MySQL.query.await('INSERT IGNORE INTO rp_phone_group_members (group_id,citizenid) VALUES (?,?)',{tonumber(args[2]),c}); notify(src,'Gruppe beigetreten.','success'); return end
 if args[1] and tonumber(args[1]) then local gid=tonumber(args[1]); table.remove(args,1); local text=table.concat(args,' ')
  local member=MySQL.single.await('SELECT 1 AS ok FROM rp_phone_group_members WHERE group_id=? AND citizenid=?',{gid,c}); if not member then notify(src,'Nicht in dieser Gruppe.','error') return end
  MySQL.insert.await('INSERT INTO rp_phone_group_messages (group_id,citizenid,body) VALUES (?,?,?)',{gid,c,text})
  local members=MySQL.query.await('SELECT citizenid FROM rp_phone_group_members WHERE group_id=?',{gid}) or {}
  for _,s in ipairs(GetPlayers()) do local t=tonumber(s); for _,m in ipairs(members) do if cid(t)==m.citizenid and t~=src then notify(t,'Gruppe #'..gid..' '..charName(c)..': '..text) end end end
  notify(src,'Nachricht gesendet.','success'); return end
 local rows=MySQL.query.await('SELECT g.id,g.name FROM rp_phone_groups g JOIN rp_phone_group_members m ON m.group_id=g.id WHERE m.citizenid=?',{c}) or {}
 notify(src,'Deine Gruppen: '..#rows); for _,r in ipairs(rows) do notify(src,'#'..r.id..' '..r.name..' | /gruppenchat '..r.id..' TEXT') end
 notify(src,'/gruppenchat neu NAME | /gruppenchat beitreten ID')
end,false)
RegisterCommand('kalender',function(src,args)
 local c=cid(src)
 if args[1]=='neu' and args[2] then local days=tonumber(args[2]) or 1; table.remove(args,1); table.remove(args,1); local title=table.concat(args,' ')
  MySQL.query.await('INSERT INTO rp_phone_calendar (citizenid,title,starts_at) VALUES (?,?,DATE_ADD(NOW(),INTERVAL ? DAY))',{c,title~='' and title or 'Termin',days}); notify(src,'Termin in '..days..' Tagen eingetragen.','success'); return end
 local rows=MySQL.query.await('SELECT title,starts_at FROM rp_phone_calendar WHERE citizenid=? AND starts_at>=NOW() ORDER BY starts_at LIMIT 8',{c}) or {}
 notify(src,'Termine: '..#rows); for _,r in ipairs(rows) do notify(src,tostring(r.starts_at)..' '..r.title) end; notify(src,'/kalender neu TAGE TITEL')
end,false)
RegisterCommand('erinnerung',function(src,args)
 local c=cid(src); local mins=tonumber(args[1])
 if mins then table.remove(args,1); local text=table.concat(args,' '); MySQL.query.await('INSERT INTO rp_phone_reminders (citizenid,body,remind_at) VALUES (?,?,DATE_ADD(NOW(),INTERVAL ? MINUTE))',{c,text,mins})
  SetTimeout(mins*60000,function() if GetPlayerName(src) then notify(src,'Erinnerung: '..text,'warning') end end); notify(src,'Erinnerung in '..mins..' Min. gesetzt.','success'); return end
 local rows=MySQL.query.await('SELECT body,remind_at FROM rp_phone_reminders WHERE citizenid=? AND remind_at>=NOW() ORDER BY remind_at LIMIT 8',{c}) or {}
 for _,r in ipairs(rows) do notify(src,tostring(r.remind_at)..' '..r.body) end; notify(src,'/erinnerung MINUTEN TEXT')
end,false)
RegisterCommand('lautsprecher',function(src,args)
 local on=args[1]=='an' and 1 or 0; MySQL.query.await('INSERT INTO rp_phone_speaker (citizenid,speaker_on) VALUES (?,?) ON DUPLICATE KEY UPDATE speaker_on=VALUES(speaker_on)',{cid(src),on})
 TriggerClientEvent('handy_plus:speaker',src,on==1); notify(src,'Handy-Lautsprecher '..(on==1 and 'AN (Umgebung hoert mit)' or 'aus'),'success')
end,false)
RegisterCommand('sos',function(src)
 local x,y,z=coords(src); local id=MySQL.insert.await('INSERT INTO rp_sos_log (citizenid,x,y,z) VALUES (?,?,?,?)',{cid(src),x,y,z})
 MySQL.insert.await('INSERT INTO rp_dispatch_calls (agency,caller_citizenid,description,priority,x,y,z,status) VALUES (?,?,?,?,?,?,?,?)',{'police',cid(src),'SOS-Notruf Handy Plus',1,x,y,z,'offen'})
 MySQL.insert.await('INSERT INTO rp_dispatch_calls (agency,caller_citizenid,description,priority,x,y,z,status) VALUES (?,?,?,?,?,?,?,?)',{'ambulance',cid(src),'SOS-Notruf Handy Plus',1,x,y,z,'offen'})
 notify(src,'SOS #'..id..' an Polizei und Rettung gesendet.','success')
end,false)
RegisterCommand('kontaktteilen',function(src,args)
 local target=tonumber(args[1]) or 0; local tc=cid(target); if not tc then notify(src,'/kontaktteilen ID','error') return end
 local me=MySQL.single.await('SELECT firstname,lastname,phone FROM rp_characters WHERE citizenid=?',{cid(src)})
 MySQL.query.await('INSERT INTO rp_phone_contacts (citizenid,contact_citizenid,name) VALUES (?,?,?) ON DUPLICATE KEY UPDATE name=VALUES(name)',{tc,cid(src),(me.firstname..' '..me.lastname)})
 notify(src,'Kontakt geteilt.','success'); notify(target,'Neuer Kontakt: '..me.firstname..' '..me.lastname..' '..(me.phone or ''),'success')
end,false)
