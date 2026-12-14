-- Eisenach RP v16 Systemcheck: DB-Diagnose + Live-Test-Checkliste.
-- Alles SQL, serverseitig geprueft, ACE-geschuetzt, keine Secrets, 100% Selfmade.
local TITLE = 'Systemcheck Eisenach RP'
local lastRun = {}
local lastResult = nil

local function cid(src) local ok,p=pcall(function() return exports.qbx_core:GetPlayer(src) end); if ok and p and p.PlayerData then return p.PlayerData.citizenid end; return nil end
local function notify(src,msg,typ)
  if src==0 then print(('[%s] %s'):format(TITLE,msg)); return end
  TriggerClientEvent('ox_lib:notify',src,{title=TITLE,description=msg,type=typ or 'inform'})
end
local function isAce(src,ace) return src==0 or IsPlayerAceAllowed(src,ace) end
local function scalar(sql,params) local ok,v=pcall(function() return MySQL.scalar.await(sql,params or {}) end); if ok then return tonumber(v) or 0 end; return -1 end

local CHECKS = {
  {key='tabellen', label='SQL-Tabellen (rp_*)', sql="SELECT COUNT(*) FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME LIKE 'rp\\_%'"},
  {key='items', label='Items mit Bildern', sql='SELECT COUNT(*) FROM rp_items WHERE active=1'},
  {key='haeuser', label='Kaufbare Haeuser', sql='SELECT COUNT(*) FROM rp_houses'},
  {key='jobs', label='Jobs/Fraktionen', sql='SELECT COUNT(*) FROM rp_jobs'},
  {key='orte', label='Orte/Blips', sql='SELECT COUNT(*) FROM rp_locations'},
  {key='settings', label='Einstellungen', sql='SELECT COUNT(*) FROM rp_settings'},
  {key='resources', label='Resources in Registry', sql='SELECT COUNT(*) FROM rp_resource_registry'},
  {key='aktivitaeten', label='Aktivitaeten', sql='SELECT COUNT(*) FROM rp_activities'},
}

local function runChecks(src)
  local now=os.time()
  if src~=0 and lastRun[src] and now-lastRun[src]<10 then notify(src,'Bitte 10 Sekunden warten.','error'); return end
  lastRun[src]=now
  local mins={}
  local rows=MySQL.query.await('SELECT check_key,min_expected FROM rp_system_checks WHERE active=1') or {}
  for _,r in ipairs(rows) do mins[r.check_key]=tonumber(r.min_expected) or 0 end
  local okCount,warnCount,lines=0,0,{}
  for _,c in ipairs(CHECKS) do
    local value=scalar(c.sql); local min=mins[c.key] or 0
    local ok=value>=min
    if ok then okCount=okCount+1 else warnCount=warnCount+1 end
    lines[#lines+1]=('%s: %s (mind. %s) %s'):format(c.label,value,min,ok and 'OK' or 'WARNUNG')
  end
  local details=table.concat(lines,'\n')
  MySQL.insert.await('INSERT INTO rp_system_check_runs (admin_citizenid,ok_count,warn_count,details) VALUES (?,?,?,?)',{cid(src) or 'console',okCount,warnCount,details})
  lastResult={ok=okCount,warn=warnCount,at=now}
  notify(src,('Ergebnis: %d OK, %d Warnungen. Details im Chat/Serverlog und rp_system_check_runs.'):format(okCount,warnCount),warnCount==0 and 'success' or 'warning')
  for _,line in ipairs(lines) do notify(src,line) end
  if src~=0 then TriggerClientEvent('system_check:result',src,okCount,warnCount) end
end

RegisterCommand('systemcheck',function(src)
  if not isAce(src,'eisenach.admin') then notify(src,'Nur Admin+.','error'); return end
  runChecks(src)
end,false)

RegisterCommand('dbstatus',function(src)
  if not isAce(src,'eisenach.support') then notify(src,'Nur Team.','error'); return end
  local tables=scalar("SELECT COUNT(*) FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME LIKE 'rp\\_%'")
  local migrations=scalar('SELECT COUNT(*) FROM rp_migrations')
  local latest=MySQL.scalar.await('SELECT MAX(version) FROM rp_migrations') or '-'
  local chars=scalar('SELECT COUNT(*) FROM rp_characters')
  notify(src,('Datenbank: %d rp-Tabellen, %d Migrationen (letzte: %s), %d Charaktere, %d Spieler online.'):format(tables,migrations,latest,chars,#GetPlayers()))
  if lastResult then notify(src,('Letzter Systemcheck: %d OK, %d Warnungen.'):format(lastResult.ok,lastResult.warn)) end
end,false)

RegisterCommand('livetest',function(src,args)
  if not isAce(src,'eisenach.support') then notify(src,'Nur Team.','error'); return end
  local action=(args[1] or ''):lower()
  if action=='fertig' or action=='offen' then
    if not isAce(src,'eisenach.admin') then notify(src,'Nur Admin+ darf abhaken.','error'); return end
    local key=args[2]; if not key then notify(src,'/livetest fertig STEP_KEY','error'); return end
    local step=MySQL.single.await('SELECT step_key,title FROM rp_livetest_steps WHERE step_key=? AND active=1',{key})
    if not step then notify(src,'Schritt nicht gefunden. /livetest zeigt alle Keys.','error'); return end
    local status=action=='fertig' and 'fertig' or 'offen'
    MySQL.insert.await('INSERT INTO rp_livetest_progress (step_key,status,updated_by) VALUES (?,?,?) ON DUPLICATE KEY UPDATE status=VALUES(status),updated_by=VALUES(updated_by)',{key,status,cid(src) or 'console'})
    notify(src,('Live-Test "%s" ist jetzt %s.'):format(step.title,status),'success'); return
  end
  if action=='reset' then
    if not isAce(src,'eisenach.owner') then notify(src,'Nur Owner darf zuruecksetzen.','error'); return end
    MySQL.update.await("UPDATE rp_livetest_progress SET status='offen'")
    notify(src,'Live-Test-Checkliste zurueckgesetzt.','success'); return
  end
  local rows=MySQL.query.await([[SELECT s.step_key,s.category,s.title,s.command_hint,COALESCE(p.status,'offen') AS status
    FROM rp_livetest_steps s LEFT JOIN rp_livetest_progress p ON p.step_key=s.step_key
    WHERE s.active=1 ORDER BY s.sort_order LIMIT 30]]) or {}
  local done=0; for _,r in ipairs(rows) do if r.status=='fertig' then done=done+1 end end
  notify(src,('Live-Test: %d von %d Schritten fertig. Abhaken: /livetest fertig STEP_KEY'):format(done,#rows))
  for _,r in ipairs(rows) do
    notify(src,('%s [%s] %s (%s) %s'):format(r.status=='fertig' and 'OK' or '--',r.category,r.title,r.step_key,r.command_hint or ''))
  end
end,false)

RegisterCommand('backupinfo',function(src)
  if not isAce(src,'eisenach.admin') then notify(src,'Nur Admin+.','error'); return end
  notify(src,'Backup: MariaDB-Dump der Datenbank eisenach_rp regelmaessig sichern (mysqldump), dazu resources/ + config/custom.cfg ohne Passwoerter kopieren.')
  notify(src,'Vor jedem Update: Backup machen, dann eine SQL sql/eisenach_rp_komplett.sql importieren, Server neu starten, /systemcheck ausfuehren.')
end,false)

exports('GetLastCheck',function() return lastResult end)
