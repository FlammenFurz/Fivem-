-- Eisenach RP v15 Jobs Plus: Karriere/Aufstieg, Auftragsbrett, Crafting-Baum, Firmenvertraege, Dienstplan, Befoerderung
-- Alles SQL, serverseitig geprueft, 100% Selfmade, kein echtes Geld/Krypto.
local TITLE = 'Jobs Plus Eisenach RP'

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

RegisterCommand('karriere',function(src)
 local c=cid(src); local j,g=jobOf(src); if not c then return end
 local row=MySQL.single.await('SELECT xp,level FROM rp_career_progress WHERE citizenid=? AND job=?',{c,j})
 notify(src,('Karriere %s Rang %d: Level %s, XP %s. /auftragsbrett, /craftingbaum, /dienstplan'):format(j,g,row and row.level or 1,row and row.xp or 0))
end,false)
RegisterCommand('auftragsbrett',function(src,args)
 local c=cid(src); local j=jobOf(src)
 if args[1]=='nehmen' and args[2] then local changed=MySQL.update.await("UPDATE rp_contract_board SET status='genommen',taken_by=? WHERE id=? AND status='offen' AND (job=? OR job='alle')",{c,tonumber(args[2]),j})
  notify(src,changed and changed>0 and 'Auftrag uebernommen.' or 'Auftrag nicht verfuegbar.',changed and changed>0 and 'success' or 'error'); return end
 if args[1]=='fertig' and args[2] then local row=MySQL.single.await("SELECT * FROM rp_contract_board WHERE id=? AND taken_by=? AND status='genommen'",{tonumber(args[2]),c})
  if not row then notify(src,'Kein eigener offener Auftrag.','error') return end
  MySQL.update.await("UPDATE rp_contract_board SET status='fertig',done_at=CURRENT_TIMESTAMP WHERE id=?",{row.id}); credit(src,row.reward,'Auftrag '..row.title)
  MySQL.query.await('INSERT INTO rp_career_progress (citizenid,job,xp,level) VALUES (?,?,?,1) ON DUPLICATE KEY UPDATE xp=xp+VALUES(xp),level=1+FLOOR((xp+VALUES(xp))/500)',{c,j,row.xp})
  notify(src,('Auftrag fertig: +%s EUR, +%s XP'):format(row.reward,row.xp),'success'); return end
 local rows=MySQL.query.await("SELECT * FROM rp_contract_board WHERE status='offen' AND (job=? OR job='alle') ORDER BY reward DESC LIMIT 8",{j}) or {}
 notify(src,'Offene Auftraege fuer '..j..': '..#rows); for _,r in ipairs(rows) do notify(src,('#%d %s: %s EUR /auftragsbrett nehmen %d'):format(r.id,r.title,r.reward,r.id)) end
end,false)
RegisterCommand('craftingbaum',function(src)
 local rows=MySQL.query.await('SELECT * FROM rp_crafting_tree WHERE active=1 ORDER BY tier,sort_order') or {}
 notify(src,'Crafting-Baum (Stufen freischalten mit Karriere-XP):')
 for _,r in ipairs(rows) do notify(src,('Stufe %d %s: braucht %s XP, Ergebnis %s'):format(r.tier,r.label,r.xp_required,r.result_item)) end
end,false)
RegisterCommand('firmenvertrag',function(src,args)
 local c=cid(src); local comp=MySQL.single.await('SELECT * FROM rp_companies WHERE owner_citizenid=? LIMIT 1',{c})
 if args[1]=='neu' and args[2] and args[3] then if not comp then notify(src,'Nur Firmeninhaber.','error') return end
  local id=MySQL.insert.await('INSERT INTO rp_company_contracts (company_id,partner_name,monthly_amount,note) VALUES (?,?,?,?)',{comp.id,args[2],tonumber(args[3]) or 0,table.concat(args,' ',4)})
  notify(src,'Firmenvertrag #'..id..' mit '..args[2]..' angelegt.','success'); return end
 if not comp then notify(src,'Keine eigene Firma. /firma gruenden','error') return end
 local rows=MySQL.query.await('SELECT * FROM rp_company_contracts WHERE company_id=? AND active=1',{comp.id}) or {}
 notify(src,'Vertraege von '..comp.name..': '..#rows); for _,r in ipairs(rows) do notify(src,('#%d %s: %s EUR/Monat'):format(r.id,r.partner_name,r.monthly_amount)) end
 notify(src,'Neu: /firmenvertrag neu PARTNER BETRAG NOTIZ')
end,false)
RegisterCommand('dienstplan',function(src,args)
 local c=cid(src); local j,g=jobOf(src)
 if args[1]=='eintragen' then MySQL.query.await('INSERT INTO rp_duty_roster (citizenid,job,shift_label) VALUES (?,?,?) ON DUPLICATE KEY UPDATE shift_label=VALUES(shift_label)',{c,j,args[2] or 'Tagschicht'})
  notify(src,'In Dienstplan eingetragen: '..j..' '..(args[2] or 'Tagschicht'),'success'); return end
 local rows=MySQL.query.await('SELECT r.shift_label,c.firstname,c.lastname FROM rp_duty_roster r JOIN rp_characters c ON c.citizenid=r.citizenid WHERE r.job=? LIMIT 10',{j}) or {}
 notify(src,'Dienstplan '..j..': '..#rows); for _,r in ipairs(rows) do notify(src,r.firstname..' '..r.lastname..' - '..r.shift_label) end
 notify(src,'/dienstplan eintragen Frueh|Tag|Spaet|Nacht')
end,false)
RegisterCommand('befoerderung',function(src,args)
 local j,g=jobOf(src); if g<3 and not isAce(src,'eisenach.admin') then notify(src,'Nur Leitung (Rang 3+) oder Admin.','error') return end
 local target=tonumber(args[1]) or 0; local tc=cid(target); local newGrade=math.max(0,math.min(5,tonumber(args[2]) or 0))
 if not tc then notify(src,'/befoerderung ID RANG','error') return end
 local tj=jobOf(target); MySQL.update.await('UPDATE rp_player_jobs SET grade=? WHERE citizenid=? AND job=?',{newGrade,tc,tj})
 MySQL.update.await('UPDATE rp_characters SET job_grade=? WHERE citizenid=?',{newGrade,tc})
 MySQL.insert.await('INSERT INTO rp_promotions (citizenid,job,old_grade,new_grade,by_citizenid) VALUES (?,?,?,?,?)',{tc,tj,0,newGrade,cid(src)})
 notify(src,charName(tc)..' befoerdert auf Rang '..newGrade,'success'); notify(target,'Du wurdest befoerdert auf Rang '..newGrade,'success')
end,false)
