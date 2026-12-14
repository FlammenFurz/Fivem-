-- Spieldaten aus SQL (eisenach_db-Cache), Reload per /dbreload
CreateThread(function() while not exports.eisenach_db:IsReady() do Wait(100) end Config = exports.eisenach_db:GetConfig('eisenach_admin') end)
AddEventHandler('eisenach_db:reloaded', function() Config = exports.eisenach_db:GetConfig('eisenach_admin') end)

-- Gemeinsame Server-Hilfen (SQL ueber oxmysql, QBox defensiv)
local cooldowns = {}
local function cid(src)
    local ok, p = pcall(function() return exports.qbx_core:GetPlayer(src) end)
    if ok and p and p.PlayerData then return p.PlayerData.citizenid end
    return nil
end
local function player(src)
    local ok, p = pcall(function() return exports.qbx_core:GetPlayer(src) end)
    if ok then return p end return nil
end
local function notify(src, msg, typ)
    TriggerClientEvent('ox_lib:notify', src, { title = 'Eisenach RP', description = msg, type = typ or 'inform' })
end
local function log(category, citizenid, message)
    MySQL.insert.await('INSERT INTO rp_logs (category, citizenid, message) VALUES (?, ?, ?)', { category, citizenid, message })
end
local function cooldown(src, key, seconds)
    local k = src .. ':' .. key
    local now = os.time()
    if cooldowns[k] and cooldowns[k] > now then return false end
    cooldowns[k] = now + seconds
    return true
end
local function near(src, x, y, z, dist)
    local ped = GetPlayerPed(src)
    if ped == 0 then return false end
    local c = GetEntityCoords(ped)
    return #(c - vector3(x, y, z)) <= (dist or 5.0)
end
local function ensureAccount(citizenid)
    local acc = MySQL.single.await('SELECT * FROM rp_accounts WHERE citizenid = ?', { citizenid })
    if not acc then
        local iban = 'DE' .. tostring(math.random(1000000000, 1999999999)) .. tostring(math.random(10000000, 99999999))
        MySQL.insert.await('INSERT INTO rp_accounts (citizenid, iban, balance, cash) VALUES (?, ?, ?, ?)', { citizenid, iban, Config.StartBalance or 0, Config.StartCash or 0 })
        acc = MySQL.single.await('SELECT * FROM rp_accounts WHERE citizenid = ?', { citizenid })
    end
    return acc
end
-- Geld: kind = 'balance' (Konto) oder 'cash' (Bargeld), alles mit Transaktions-Log
local function addMoney(citizenid, kind, amount, reason)
    amount = math.floor(amount * 100) / 100
    if amount <= 0 then return false end
    ensureAccount(citizenid)
    MySQL.update.await('UPDATE rp_accounts SET ' .. kind .. ' = ' .. kind .. ' + ? WHERE citizenid = ?', { amount, citizenid })
    local acc = MySQL.single.await('SELECT * FROM rp_accounts WHERE citizenid = ?', { citizenid })
    MySQL.insert.await('INSERT INTO rp_transactions (citizenid, type, amount, balance_after, reason) VALUES (?, ?, ?, ?, ?)',
        { citizenid, kind == 'balance' and 'einzahlung' or 'bargeld_plus', amount, acc.balance, reason or '' })
    return true
end
local function removeMoney(citizenid, kind, amount, reason)
    amount = math.floor(amount * 100) / 100
    if amount <= 0 then return false end
    local acc = ensureAccount(citizenid)
    if tonumber(acc[kind]) < amount then return false end
    local changed = MySQL.update.await('UPDATE rp_accounts SET ' .. kind .. ' = ' .. kind .. ' - ? WHERE citizenid = ? AND ' .. kind .. ' >= ?', { amount, citizenid, amount })
    if not changed or changed == 0 then return false end
    local after = MySQL.single.await('SELECT * FROM rp_accounts WHERE citizenid = ?', { citizenid })
    MySQL.insert.await('INSERT INTO rp_transactions (citizenid, type, amount, balance_after, reason) VALUES (?, ?, ?, ?, ?)',
        { citizenid, kind == 'balance' and 'auszahlung' or 'bargeld_minus', -amount, after.balance, reason or '' })
    return true
end
local function euro(v) return string.format('%.2f Euro', tonumber(v) or 0) end

local function roleLevel(src)
    if IsPlayerAceAllowed(src, 'eisenach.owner') then return 4, 'Owner' end
    if IsPlayerAceAllowed(src, 'eisenach.admin') then return 3, 'Admin' end
    if IsPlayerAceAllowed(src, 'eisenach.mod') then return 2, 'Mod' end
    if IsPlayerAceAllowed(src, 'eisenach.support') then return 1, 'Support' end
    return 0, 'Spieler'
end
local function isAdmin(src) return roleLevel(src) >= 3 end
local function isTeam(src) return roleLevel(src) >= 1 end
local function adminLog(src, action, target, details)
    MySQL.insert.await('INSERT INTO rp_admin_logs (admin, action, target, details) VALUES (?, ?, ?, ?)',
        { GetPlayerName(src) or tostring(src), action, target and tostring(target) or nil, details or '' })
    print(('[Eisenach Admin] %s: %s -> %s %s'):format(GetPlayerName(src) or src, action, tostring(target), details or ''))
end
local function guardLevel(src, level)
    local current, role = roleLevel(src)
    if current < level then
        notify(src, 'Keine Berechtigung fuer deine Rolle (' .. role .. ').', 'error')
        MySQL.insert.await('INSERT INTO rp_security_events (citizenid, source, event, details) VALUES (?, ?, ?, ?)',
            { cid(src), src, 'admin_zugriff_verweigert', 'Rolle ' .. role .. ', benoetigt Level ' .. level })
        return false
    end
    if not cooldown(src, 'admin_befehl', Config.AdminCommandCooldownSec or 1) then
        notify(src, 'Bitte kurz warten.', 'warning') return false
    end
    return true
end
local function guard(src) return guardLevel(src, 3) end
RegisterCommand('admin', function(src)
    if not guardLevel(src, 1) then return end
    local _, role = roleLevel(src); notify(src, 'Team (' .. role .. '): /adminhilfe, Spieler online: ' .. #GetPlayers())
    for _, s in ipairs(GetPlayers()) do notify(src, s .. ' - ' .. (GetPlayerName(tonumber(s)) or '?')) end
end, false)
RegisterCommand('adminhilfe', function(src)
    if not guardLevel(src, 1) then return end
    notify(src, '/goto ID /bring ID /noclip /invisible /godmode /heal ID /revive ID /freeze ID /unfreeze ID')
    notify(src, '/givemoney ID BETRAG /removemoney ID BETRAG /setjobadmin ID JOB RANG /kick ID GRUND /ban ID TAGE GRUND /unban LICENSE /warn ID GRUND /warns ID')
    notify(src, '/jail ID MINUTEN GRUND /unjail ID /car MODELL /repair /dv /weather TYP /time STUNDE /announce TEXT')
    notify(src, 'Support: /reports /reportuebernehmen ID /closereport ID /spielerinfo ID | Mod: /adminnotiz ID TEXT /adminnotizen ID | Admin: /whitelist /serverstatus | Rollen: Support<Mod<Admin<Owner')
end, false)
local returnPos = {}
RegisterCommand('goto', function(src, args)
    if not guardLevel(src, 2) then return end
    local target = tonumber(args[1]) or 0; local ped = GetPlayerPed(target)
    if ped == 0 then notify(src, 'Spieler nicht gefunden.', 'error') return end
    local c = GetEntityCoords(GetPlayerPed(src)); returnPos[src] = c
    local t = GetEntityCoords(ped)
    TriggerClientEvent('eisenach_admin:teleport', src, t.x, t.y, t.z + 1.0)
    adminLog(src, 'goto', target)
end, false)
RegisterCommand('bring', function(src, args)
    if not guardLevel(src, 2) then return end
    local target = tonumber(args[1]) or 0
    if GetPlayerPed(target) == 0 then return end
    local c = GetEntityCoords(GetPlayerPed(src))
    TriggerClientEvent('eisenach_admin:teleport', target, c.x + 1.0, c.y, c.z)
    adminLog(src, 'bring', target)
end, false)
RegisterCommand('returnback', function(src)
    if not guardLevel(src, 2) or not returnPos[src] then return end
    local c = returnPos[src]
    TriggerClientEvent('eisenach_admin:teleport', src, c.x, c.y, c.z)
end, false)
RegisterCommand('noclip', function(src) if guardLevel(src, 2) then TriggerClientEvent('eisenach_admin:noclip', src); adminLog(src, 'noclip') end end, false)
RegisterCommand('invisible', function(src) if guardLevel(src, 2) then TriggerClientEvent('eisenach_admin:toggle', src, 'invisible'); adminLog(src, 'invisible') end end, false)
RegisterCommand('godmode', function(src) if guard(src) then TriggerClientEvent('eisenach_admin:toggle', src, 'godmode'); adminLog(src, 'godmode') end end, false)
RegisterCommand('heal', function(src, args)
    if not guardLevel(src, 2) then return end
    local target = tonumber(args[1]) or src
    TriggerClientEvent('eisenach_admin:toggle', target, 'heal')
    local tc = cid(target)
    if tc then MySQL.update.await('UPDATE rp_needs SET hunger = 100, thirst = 100, stress = 0 WHERE citizenid = ?', { tc }) end
    adminLog(src, 'heal', target)
end, false)
RegisterCommand('revive', function(src, args)
    if not guardLevel(src, 1) then return end
    local target = tonumber(args[1]) or src
    TriggerClientEvent('eisenach_admin:toggle', target, 'heal')
    pcall(function() exports.qbx_core:Revive(target) end)
    adminLog(src, 'revive', target)
end, false)
RegisterCommand('freeze', function(src, args) if guardLevel(src, 2) then TriggerClientEvent('eisenach_admin:toggle', tonumber(args[1]) or 0, 'freeze'); adminLog(src, 'freeze', args[1]) end end, false)
RegisterCommand('unfreeze', function(src, args) if guardLevel(src, 2) then TriggerClientEvent('eisenach_admin:toggle', tonumber(args[1]) or 0, 'unfreeze'); adminLog(src, 'unfreeze', args[1]) end end, false)
RegisterCommand('givemoney', function(src, args)
    if not guard(src) then return end
    local target = tonumber(args[1]) or 0; local _, role = roleLevel(src); local limit = (Config.RoleMoneyLimit and Config.RoleMoneyLimit[role:lower()]) or Config.MaxMoney; local amount = math.min(tonumber(args[2]) or 0, limit)
    local tc = cid(target)
    if tc and amount > 0 then addMoney(tc, 'balance', amount, 'Admin'); notify(src, euro(amount) .. ' gegeben.', 'success'); adminLog(src, 'givemoney', target, tostring(amount)) end
end, false)
RegisterCommand('removemoney', function(src, args)
    if not guard(src) then return end
    local target = tonumber(args[1]) or 0; local _, role = roleLevel(src); local limit = (Config.RoleMoneyLimit and Config.RoleMoneyLimit[role:lower()]) or Config.MaxMoney; local amount = math.min(tonumber(args[2]) or 0, limit)
    local tc = cid(target)
    if tc and removeMoney(tc, 'balance', amount, 'Admin-Abzug') then notify(src, euro(amount) .. ' abgezogen.', 'success'); adminLog(src, 'removemoney', target, tostring(amount)) end
end, false)
RegisterCommand('setjobadmin', function(src, args)
    if not guard(src) then return end
    local target = tonumber(args[1]) or 0
    local ok = pcall(function() exports.eisenach_jobs:SetJob(target, args[2] or 'arbeitslos', tonumber(args[3]) or 0, cid(src), 'admin_gesetzt') end)
    notify(src, ok and 'Job gesetzt.' or 'Fehler.', ok and 'success' or 'error')
    adminLog(src, 'setjob', target, (args[2] or '') .. ' ' .. (args[3] or ''))
end, false)
RegisterCommand('kick', function(src, args)
    if not guardLevel(src, 2) then return end
    local target = tonumber(args[1]) or 0; table.remove(args, 1)
    adminLog(src, 'kick', target, table.concat(args, ' '))
    DropPlayer(target, 'Gekickt: ' .. table.concat(args, ' '))
end, false)
RegisterCommand('ban', function(src, args)
    if not guard(src) then return end
    local target = tonumber(args[1]) or 0; local days = tonumber(args[2]) or 0
    table.remove(args, 1); table.remove(args, 1)
    local p = player(target); if not p then notify(src, 'Spieler nicht gefunden.', 'error') return end
    local reason = table.concat(args, ' ')
    if days > 0 then
        MySQL.insert.await('INSERT INTO rp_admin_bans (license, citizenid, reason, banned_by, expires_at) VALUES (?, ?, ?, ?, DATE_ADD(NOW(), INTERVAL ? DAY))',
            { p.PlayerData.license, p.PlayerData.citizenid, reason, GetPlayerName(src), days })
    else
        MySQL.insert.await('INSERT INTO rp_admin_bans (license, citizenid, reason, banned_by) VALUES (?, ?, ?, ?)',
            { p.PlayerData.license, p.PlayerData.citizenid, reason, GetPlayerName(src) })
    end
    adminLog(src, 'ban', target, reason)
    DropPlayer(target, 'Gebannt: ' .. reason)
end, false)
RegisterCommand('unban', function(src, args)
    if not guard(src) or not args[1] then return end
    local changed = MySQL.update.await('DELETE FROM rp_admin_bans WHERE license = ?', { args[1] })
    notify(src, 'Bans entfernt: ' .. tostring(changed), 'success'); adminLog(src, 'unban', args[1])
end, false)
RegisterCommand('warn', function(src, args)
    if not guardLevel(src, 2) then return end
    local target = tonumber(args[1]) or 0; table.remove(args, 1)
    local tc = cid(target); if not tc then return end
    MySQL.insert.await('INSERT INTO rp_admin_warns (citizenid, reason, warned_by) VALUES (?, ?, ?)',
        { tc, table.concat(args, ' '), GetPlayerName(src) })
    notify(target, 'Verwarnung: ' .. table.concat(args, ' '), 'warning')
    adminLog(src, 'warn', target, table.concat(args, ' '))
end, false)
RegisterCommand('warns', function(src, args)
    if not guardLevel(src, 1) then return end
    local tc = cid(tonumber(args[1]) or src); if not tc then return end
    local rows = MySQL.query.await('SELECT * FROM rp_admin_warns WHERE citizenid = ? ORDER BY id DESC LIMIT 10', { tc }) or {}
    notify(src, 'Verwarnungen: ' .. #rows)
    for _, r in ipairs(rows) do notify(src, r.reason .. ' (' .. r.warned_by .. ')') end
end, false)
RegisterCommand('jail', function(src, args)
    if not guardLevel(src, 2) then return end
    local target = tonumber(args[1]) or 0; local minutes = tonumber(args[2]) or 10
    table.remove(args, 1); table.remove(args, 1)
    local tc = cid(target); if not tc then return end
    MySQL.insert.await('INSERT INTO rp_jail (citizenid, reason, minutes) VALUES (?, ?, ?)', { tc, table.concat(args, ' '), minutes })
    TriggerClientEvent('eisenach_admin:teleport', target, Config.Jail.x, Config.Jail.y, Config.Jail.z)
    notify(target, 'Admin-Gefaengnis: ' .. minutes .. ' Minuten.', 'warning')
    adminLog(src, 'jail', target, tostring(minutes))
end, false)
RegisterCommand('unjail', function(src, args)
    if not guardLevel(src, 2) then return end
    local target = tonumber(args[1]) or 0; local tc = cid(target); if not tc then return end
    MySQL.update.await('UPDATE rp_jail SET released_at = CURRENT_TIMESTAMP WHERE citizenid = ? AND released_at IS NULL', { tc })
    TriggerClientEvent('eisenach_admin:teleport', target, 441.0, -981.0, 30.7)
    adminLog(src, 'unjail', target)
end, false)
RegisterCommand('car', function(src, args)
    if not guardLevel(src, 2) then return end
    local model = args[1] or 'panto'
    local c = GetEntityCoords(GetPlayerPed(src))
    local veh = CreateVehicle(GetHashKey(model), c.x + 2.0, c.y, c.z, GetEntityHeading(GetPlayerPed(src)), true, false)
    if veh ~= 0 then SetPedIntoVehicle(GetPlayerPed(src), veh, -1) end
    adminLog(src, 'car', nil, model)
end, false)
RegisterCommand('repair', function(src)
    if not guardLevel(src, 2) then return end
    local veh = GetVehiclePedIsIn(GetPlayerPed(src), false)
    if veh ~= 0 then SetVehicleFixed(veh); notify(src, 'Repariert.', 'success') end
end, false)
RegisterCommand('dv', function(src)
    if not guardLevel(src, 2) then return end
    local veh = GetVehiclePedIsIn(GetPlayerPed(src), false)
    if veh ~= 0 then DeleteEntity(veh) end
end, false)
RegisterCommand('weather', function(src, args)
    if not guardLevel(src, 2) then return end
    TriggerClientEvent('eisenach_admin:weather', -1, (args[1] or 'CLEAR'):upper())
    adminLog(src, 'weather', nil, args[1])
end, false)
RegisterCommand('time', function(src, args)
    if not guardLevel(src, 2) then return end
    TriggerClientEvent('eisenach_admin:time', -1, tonumber(args[1]) or 12)
    adminLog(src, 'time', nil, args[1])
end, false)
RegisterCommand('announce', function(src, args)
    if not guardLevel(src, 2) then return end
    TriggerClientEvent('ox_lib:notify', -1, { title = 'Eisenach RP Ankündigung', description = table.concat(args, ' '), type = 'inform' })
    adminLog(src, 'announce', nil, table.concat(args, ' '))
end, false)
-- Reports/Tickets in SQL
RegisterCommand('report', function(src, args)
    local citizenid = cid(src)
    local priorities = { niedrig = true, normal = true, hoch = true, dringend = true }
    local priority = 'normal'
    if args[1] and priorities[args[1]:lower()] then priority = args[1]:lower(); table.remove(args, 1) end
    local text = table.concat(args, ' ')
    if not citizenid or text == '' or #text > 512 then notify(src, '/report [niedrig|normal|hoch|dringend] TEXT', 'error') return end
    if not cooldown(src, 'report', 60) then notify(src, 'Bitte kurz warten.', 'warning') return end
    local id = MySQL.insert.await('INSERT INTO rp_reports (citizenid, priority, message) VALUES (?, ?, ?)', { citizenid, priority, text })
    notify(src, 'Report #' .. id .. ' (' .. priority .. ') gesendet. Das Team meldet sich.', 'success')
    for _, s in ipairs(GetPlayers()) do
        if isTeam(tonumber(s)) then notify(tonumber(s), 'Neuer Report #' .. id .. ' [' .. priority .. '] von ' .. GetPlayerName(src) .. ': ' .. text, 'warning') end
    end
end, false)
RegisterCommand('reports', function(src)
    if not guardLevel(src, 1) then return end
    local rows = MySQL.query.await([[SELECT * FROM rp_reports WHERE status = 'offen'
        ORDER BY FIELD(priority, 'dringend', 'hoch', 'normal', 'niedrig'), created_at LIMIT 10]]) or {}
    notify(src, 'Offene Reports: ' .. #rows)
    for _, r in ipairs(rows) do notify(src, '#' .. r.id .. ' [' .. (r.priority or 'normal') .. '] ' .. r.citizenid .. ': ' .. r.message .. (r.assigned_to and ' | Bearbeiter: ' .. r.assigned_to or '')) end
end, false)
RegisterCommand('closereport', function(src, args)
    if not guardLevel(src, 1) then return end
    local changed = MySQL.update.await([[UPDATE rp_reports SET status = 'geschlossen', assigned_to = ?,
        assigned_citizenid = ?, closed_at = CURRENT_TIMESTAMP WHERE id = ? AND status = 'offen']],
        { GetPlayerName(src), cid(src), tonumber(args[1]) or 0 })
    notify(src, changed and changed > 0 and 'Report geschlossen.' or 'Report nicht offen gefunden.', changed and changed > 0 and 'success' or 'error')
    if changed and changed > 0 then adminLog(src, 'closereport', args[1]) end
end, false)
RegisterCommand('whitelist', function(src, args)
    if not guard(src) then return end
    if args[1] == 'add' and args[2] then
        MySQL.insert.await('INSERT IGNORE INTO rp_whitelist (license) VALUES (?)', { args[2] }); notify(src, 'Whitelist: hinzugefuegt.', 'success')
    elseif args[1] == 'remove' and args[2] then
        MySQL.update.await('DELETE FROM rp_whitelist WHERE license = ?', { args[2] }); notify(src, 'Whitelist: entfernt.', 'success')
    else notify(src, '/whitelist add|remove LICENSE') end
    adminLog(src, 'whitelist', args[2], args[1])
end, false)
RegisterCommand('spielerinfo', function(src, args)
    if not guardLevel(src, 1) then return end
    local target = tonumber(args[1]) or src; local tc = cid(target); if not tc then return end
    local ch = MySQL.single.await('SELECT * FROM rp_characters WHERE citizenid = ?', { tc })
    local acc = ensureAccount(tc)
    notify(src, ('%s %s | Job %s Rang %s | Konto %s | Bargeld %s | Tel %s'):format(
        ch.firstname, ch.lastname, ch.job, ch.job_grade, euro(acc.balance), euro(acc.cash), ch.phone or '-'))
end, false)
RegisterCommand('serverstatus', function(src)
    if not guardLevel(src, 3) then return end
    local houses = MySQL.scalar.await('SELECT COUNT(*) FROM rp_houses WHERE owner_citizenid IS NOT NULL') or 0
    local reports = MySQL.scalar.await("SELECT COUNT(*) FROM rp_reports WHERE status = 'offen'") or 0
    local orders = MySQL.scalar.await("SELECT COUNT(*) FROM rp_company_supply_orders WHERE status = 'bestellt'") or 0
    local security = MySQL.scalar.await('SELECT COUNT(*) FROM rp_security_events WHERE created_at >= DATE_SUB(NOW(), INTERVAL 1 DAY)') or 0
    notify(src, ('Spieler: %d | Verkaufte Haeuser: %d | Offene Reports: %d | Offene Lieferungen: %d | Sicherheitsereignisse 24h: %d'):format(#GetPlayers(), houses, reports, orders, security))
end, false)

RegisterCommand('adminrolle', function(src)
    local level, role = roleLevel(src)
    notify(src, 'Deine Team-Rolle: ' .. role .. ' (Level ' .. level .. '/4). Support=Reports, Mod=Kick/Warn/Jail, Admin=Ban/Geld/Whitelist, Owner=alles.')
end, false)
RegisterCommand('reportuebernehmen', function(src, args)
    if not guardLevel(src, 1) then return end
    local changed = MySQL.update.await([[UPDATE rp_reports SET assigned_to = ?, assigned_citizenid = ?
        WHERE id = ? AND status = 'offen' AND assigned_citizenid IS NULL]],
        { GetPlayerName(src), cid(src), tonumber(args[1]) or 0 })
    notify(src, changed and changed > 0 and 'Report uebernommen.' or 'Report nicht offen oder schon uebernommen.',
        changed and changed > 0 and 'success' or 'error')
    if changed and changed > 0 then adminLog(src, 'reportuebernehmen', args[1]) end
end, false)
RegisterCommand('adminnotiz', function(src, args)
    if not guardLevel(src, 2) then return end
    local target = tonumber(args[1]) or 0; table.remove(args, 1)
    local tc, text = cid(target), table.concat(args, ' ')
    if not tc or text == '' or #text > 512 then notify(src, '/adminnotiz ID TEXT', 'error') return end
    MySQL.insert.await('INSERT INTO rp_admin_notes (citizenid, author, note) VALUES (?, ?, ?)',
        { tc, GetPlayerName(src) or tostring(src), text })
    notify(src, 'Admin-Notiz gespeichert.', 'success'); adminLog(src, 'adminnotiz', target)
end, false)
RegisterCommand('adminnotizen', function(src, args)
    if not guardLevel(src, 2) then return end
    local tc = cid(tonumber(args[1]) or src); if not tc then return end
    local rows = MySQL.query.await('SELECT author, note, created_at FROM rp_admin_notes WHERE citizenid = ? ORDER BY id DESC LIMIT 10', { tc }) or {}
    notify(src, 'Admin-Notizen: ' .. #rows)
    for _, r in ipairs(rows) do notify(src, r.author .. ': ' .. r.note) end
end, false)
-- Whitelist/Ban-Pruefung beim Verbinden
AddEventHandler('playerConnecting', function(name, setKickReason, deferrals)
    local src = source
    local license
    for _, id in ipairs(GetPlayerIdentifiers(src)) do
        if id:sub(1, 8) == 'license:' then license = id:sub(9) end
    end
    if not license then return end
    local ban = MySQL.single.await('SELECT * FROM rp_admin_bans WHERE license = ? AND (expires_at IS NULL OR expires_at > NOW())', { license })
    if ban then setKickReason('Gebannt: ' .. ban.reason); CancelEvent() return end
    if Config.WhitelistEnabled then
        local wl = MySQL.single.await('SELECT * FROM rp_whitelist WHERE license = ?', { license })
        if not wl then setKickReason('Du stehst nicht auf der Whitelist von Eisenach RP.'); CancelEvent() end
    end
end)
