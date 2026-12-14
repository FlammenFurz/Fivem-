-- Eisenach RP v15 Admin Plus: Admin-Menue, Spielerakte, Wirtschaftsaudit, Wartungsmodus, Teamnotizen
-- Alles SQL, serverseitig geprueft, 100% Selfmade, kein echtes Geld/Krypto.
local TITLE = 'Admin Plus Eisenach RP'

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

RegisterCommand('adminplus',function(src)
 if not isAce(src,'eisenach.support') then notify(src,'Nur Team.','error') return end
 local players=#GetPlayers(); local reports=MySQL.scalar.await("SELECT COUNT(*) FROM rp_reports WHERE status='offen'") or 0
 local maint=MySQL.single.await('SELECT active,message FROM rp_maintenance WHERE id=1')
 notify(src,('Spieler online: %s | offene Reports: %s | Wartung: %s'):format(players,reports,maint and tonumber(maint.active)==1 and 'AN' or 'aus'))
 notify(src,'/spielersuche NAME | /spielerakte NAME | /wirtschaftsaudit | /wartung an|aus TEXT | /teamnotiz TEXT')
end,false)
RegisterCommand('spielersuche',function(src,args)
 if not isAce(src,'eisenach.support') then notify(src,'Nur Team.','error') return end
 local q='%'..(args[1] or '')..'%'; local rows=MySQL.query.await('SELECT citizenid,firstname,lastname,job,phone FROM rp_characters WHERE firstname LIKE ? OR lastname LIKE ? OR citizenid LIKE ? LIMIT 10',{q,q,q}) or {}
 notify(src,'Treffer: '..#rows); for _,r in ipairs(rows) do notify(src,('%s %s [%s] Job %s Tel. %s'):format(r.firstname,r.lastname,r.citizenid,r.job,r.phone or '-')) end
end,false)
RegisterCommand('spielerakte',function(src,args)
 if not isAce(src,'eisenach.mod') then notify(src,'Nur Mod+.','error') return end
 local q='%'..(args[1] or '')..'%'; local r=MySQL.single.await('SELECT * FROM rp_characters WHERE firstname LIKE ? OR lastname LIKE ? OR citizenid LIKE ? LIMIT 1',{q,q,q})
 if not r then notify(src,'Nicht gefunden.','error') return end
 local bal=MySQL.scalar.await('SELECT balance FROM rp_accounts WHERE citizenid=?',{r.citizenid}) or 0
 local warns=MySQL.scalar.await('SELECT COUNT(*) FROM rp_admin_warns WHERE citizenid=?',{r.citizenid}) or 0
 local houses=MySQL.scalar.await('SELECT COUNT(*) FROM rp_houses WHERE owner_citizenid=?',{r.citizenid}) or 0
 local veh=MySQL.scalar.await('SELECT COUNT(*) FROM rp_player_vehicles WHERE citizenid=?',{r.citizenid}) or 0
 local cases=MySQL.scalar.await("SELECT COUNT(*) FROM rp_court_cases WHERE defendant_citizenid=? AND status='offen'",{r.citizenid}) or 0
 notify(src,('Akte %s %s [%s]: Job %s, Konto %s EUR, Warns %s, Haeuser %s, Fahrzeuge %s, offene Faelle %s'):format(r.firstname,r.lastname,r.citizenid,r.job,bal,warns,houses,veh,cases))
 MySQL.insert.await('INSERT INTO rp_admin_actions_plus (admin_citizenid,action,target_citizenid,note) VALUES (?,?,?,?)',{cid(src) or 'console','spielerakte',r.citizenid,'Akte geoeffnet'})
end,false)
RegisterCommand('wirtschaftsaudit',function(src)
 if not isAce(src,'eisenach.admin') then notify(src,'Nur Admin+.','error') return end
 local total=MySQL.scalar.await('SELECT COALESCE(SUM(balance),0) FROM rp_accounts') or 0
 local rich=MySQL.query.await('SELECT c.firstname,c.lastname,a.balance FROM rp_accounts a JOIN rp_characters c ON c.citizenid=a.citizenid ORDER BY a.balance DESC LIMIT 5') or {}
 local id=MySQL.insert.await('INSERT INTO rp_economy_audit (admin_citizenid,total_balance,player_count) VALUES (?,?,?)',{cid(src) or 'console',total,#GetPlayers()})
 notify(src,('Audit #%d: Gesamtguthaben %s EUR, online %d'):format(id,total,#GetPlayers()))
 for _,r in ipairs(rich) do notify(src,('%s %s: %s EUR'):format(r.firstname,r.lastname,r.balance)) end
end,false)
RegisterCommand('wartung',function(src,args)
 if not isAce(src,'eisenach.admin') then notify(src,'Nur Admin+.','error') return end
 local on=args[1]=='an' and 1 or 0; table.remove(args,1); local msg=table.concat(args,' '); if msg=='' then msg='Wartungsarbeiten an Eisenach RP' end
 MySQL.update.await('UPDATE rp_maintenance SET active=?,message=?,updated_by=? WHERE id=1',{on,msg,cid(src) or 'console'})
 TriggerClientEvent('ox_lib:notify',-1,{title='Eisenach RP Wartung',description=on==1 and msg or 'Wartung beendet.',type=on==1 and 'warning' or 'success'})
end,false)
RegisterCommand('teamnotiz',function(src,args)
 if not isAce(src,'eisenach.support') then notify(src,'Nur Team.','error') return end
 local text=table.concat(args,' '); if text=='' then local rows=MySQL.query.await('SELECT note,created_at FROM rp_team_notes ORDER BY id DESC LIMIT 5') or {}; for _,r in ipairs(rows) do notify(src,tostring(r.created_at)..': '..r.note) end; return end
 MySQL.insert.await('INSERT INTO rp_team_notes (admin_citizenid,note) VALUES (?,?)',{cid(src) or 'console',text}); notify(src,'Teamnotiz gespeichert.','success')
end,false)
