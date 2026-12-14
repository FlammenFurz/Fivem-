-- Eisenach RP v15 Freizeit Plus: Vereine, Sportturniere, Sammlungen, Hobbys, Garten Plus
-- Alles SQL, serverseitig geprueft, 100% Selfmade, kein echtes Geld/Krypto.
local TITLE = 'Freizeit Plus Eisenach RP'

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

RegisterCommand('freizeit',function(src) notify(src,'Freizeit: /verein | /sportturnier | /sammlung | /hobby | /gartenplus') end,false)
RegisterCommand('verein',function(src,args)
 local c=cid(src)
 if args[1]=='gruenden' then table.remove(args,1); local name=table.concat(args,' '); if name=='' then notify(src,'/verein gruenden NAME','error') return end
  if not debit(src,setting('club_found_cost',1000),'Vereinsgruendung') then notify(src,'Nicht genug Guthaben.','error') return end
  local id=MySQL.insert.await('INSERT INTO rp_clubs (name,owner_citizenid) VALUES (?,?)',{name,c}); MySQL.insert.await('INSERT INTO rp_club_members (club_id,citizenid,role) VALUES (?,?,?)',{id,c,'vorsitz'})
  notify(src,'Verein #'..id..' '..name..' gegruendet.','success'); return end
 if args[1]=='beitreten' and args[2] then MySQL.query.await('INSERT IGNORE INTO rp_club_members (club_id,citizenid) VALUES (?,?)',{tonumber(args[2]),c}); notify(src,'Verein beigetreten.','success'); return end
 local rows=MySQL.query.await('SELECT id,name FROM rp_clubs ORDER BY id DESC LIMIT 8') or {}
 notify(src,'Vereine Eisenach/Gotha: '..#rows); for _,r in ipairs(rows) do notify(src,'#'..r.id..' '..r.name..' | /verein beitreten '..r.id) end
 notify(src,'/verein gruenden NAME')
end,false)
RegisterCommand('sportturnier',function(src,args)
 local c=cid(src)
 if args[1]=='anmelden' and args[2] then MySQL.query.await('INSERT IGNORE INTO rp_tournament_signups (tournament_id,citizenid) VALUES (?,?)',{tonumber(args[2]),c}); notify(src,'Turnier-Anmeldung gespeichert.','success'); return end
 local rows=MySQL.query.await('SELECT * FROM rp_tournaments WHERE active=1 AND starts_at>=NOW() ORDER BY starts_at LIMIT 8') or {}
 notify(src,'Sportturniere: '..#rows); for _,r in ipairs(rows) do notify(src,('#%d %s %s Preis %s EUR | /sportturnier anmelden %d'):format(r.id,r.title,tostring(r.starts_at),r.prize,r.id)) end
end,false)
RegisterCommand('sammlung',function(src)
 local rows=MySQL.query.await('SELECT * FROM rp_collections WHERE citizenid=?',{cid(src)}) or {}
 notify(src,'Deine Sammlungen: '..#rows); for _,r in ipairs(rows) do notify(src,r.collection_key..': '..r.amount..' Stueck') end
 if #rows==0 then notify(src,'Sammle Andenken, Fische, Fotos und Trophäen in Aktivitaeten.') end
end,false)
RegisterCommand('hobby',function(src,args)
 local c=cid(src)
 if args[1] then MySQL.query.await('INSERT INTO rp_hobbies (citizenid,hobby_key,xp) VALUES (?,?,10) ON DUPLICATE KEY UPDATE xp=xp+10',{c,args[1]})
  notify(src,'Hobby '..args[1]..' +10 XP','success'); return end
 local rows=MySQL.query.await('SELECT hobby_key,xp FROM rp_hobbies WHERE citizenid=? ORDER BY xp DESC',{c}) or {}
 notify(src,'Hobbys: '..#rows); for _,r in ipairs(rows) do notify(src,r.hobby_key..': '..r.xp..' XP') end
 notify(src,'/hobby angeln|jagen|fotografie|musik|fitness|garten')
end,false)
RegisterCommand('gartenplus',function(src,args)
 local c=cid(src)
 if args[1]=='pflanzen' and args[2] then MySQL.query.await('INSERT INTO rp_garden_plots (citizenid,crop,ready_at) VALUES (?,?,DATE_ADD(NOW(),INTERVAL 6 HOUR))',{c,args[2]})
  notify(src,'Gepflanzt: '..args[2]..', erntereif in 6 Std.','success'); return end
 if args[1]=='ernten' then local row=MySQL.single.await('SELECT * FROM rp_garden_plots WHERE citizenid=? AND ready_at<=NOW() AND harvested=0 LIMIT 1',{c})
  if not row then notify(src,'Nichts erntereif.','warning') return end
  MySQL.update.await('UPDATE rp_garden_plots SET harvested=1 WHERE id=?',{row.id}); credit(src,setting('garden_harvest_reward',180),'Garten Ernte '..row.crop)
  notify(src,'Ernte verkauft: '..row.crop,'success'); return end
 local rows=MySQL.query.await('SELECT crop,ready_at,harvested FROM rp_garden_plots WHERE citizenid=? ORDER BY id DESC LIMIT 8',{c}) or {}
 for _,r in ipairs(rows) do notify(src,r.crop..' bereit '..tostring(r.ready_at)..(tonumber(r.harvested)==1 and ' (geerntet)' or '')) end
 notify(src,'/gartenplus pflanzen tomate|kartoffel|kraeuter | /gartenplus ernten')
end,false)
