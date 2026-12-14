-- Eisenach RP v10 Struktur: eigener Ordner, alles SQL, 100%% Selfmade.
-- Spieldaten aus SQL (datenbank-Cache), Reload per /dbreload
CreateThread(function() while not exports.datenbank:IsReady() do Wait(100) end Config = exports.datenbank:GetConfig('jobcenter') end)
AddEventHandler('datenbank:reloaded', function() Config = exports.datenbank:GetConfig('jobcenter') end)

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

local function jobOf(src)
    local p = player(src)
    if p and p.PlayerData.job then return p.PlayerData.job.name, (p.PlayerData.job.grade and p.PlayerData.job.grade.level) or 0 end
    local citizenid = cid(src)
    local ch = citizenid and MySQL.single.await('SELECT job, job_grade FROM rp_characters WHERE citizenid = ?', { citizenid })
    return ch and ch.job or 'arbeitslos', ch and ch.job_grade or 0
end
local function setJob(src, job, grade, actorCitizenid, historyAction)
    local citizenid = cid(src); if not citizenid then return false end
    local before = MySQL.single.await('SELECT job FROM rp_characters WHERE citizenid = ?', { citizenid })
    MySQL.update.await('UPDATE rp_characters SET job = ?, job_grade = ? WHERE citizenid = ?', { job, grade, citizenid })
    MySQL.insert.await('INSERT INTO rp_player_jobs (citizenid, job, grade) VALUES (?, ?, ?) ON DUPLICATE KEY UPDATE grade = VALUES(grade)', { citizenid, job, grade })
    if before and before.job ~= job then
        MySQL.update.await('UPDATE rp_player_jobs SET on_duty = 0 WHERE citizenid = ?', { citizenid })
        pcall(function() exports.qbx_core:SetJobDuty(src, false) end)
    end
    pcall(function() exports.qbx_core:SetJob(src, job, grade) end)
    if historyAction then
        local row = MySQL.single.await('SELECT join_type FROM rp_jobs WHERE name = ?', { job })
        if row and row.join_type == 'fraktion' then pcall(function()
            MySQL.insert.await('INSERT INTO rp_faction_history (citizenid, job, action, actor_citizenid, note) VALUES (?, ?, ?, ?, ?)',
                { citizenid, job, historyAction, actorCitizenid, 'Rangstufe ' .. tostring(grade) })
        end) end
    end
    return true
end

-- Beweise / Gericht / Haft / Kaution
RegisterCommand('beweis', function(src, args)
    if jobOf(src) ~= 'police' then notify(src, 'Nur Polizei.', 'error') return end
    local label = table.concat(args, ' ')
    if label == '' then notify(src, '/beweis BESCHREIBUNG', 'error') return end
    local id = MySQL.insert.await('INSERT INTO rp_evidence (label, description, secured_by) VALUES (?, ?, ?)', { label, label, cid(src) })
    notify(src, 'Beweis #' .. id .. ' gesichert (Asservatenkammer).', 'success')
end, false)
RegisterCommand('asservaten', function(src)
    if jobOf(src) ~= 'police' and jobOf(src) ~= 'richter' then notify(src, 'Nur Polizei/Richter.', 'error') return end
    local rows = MySQL.query.await('SELECT * FROM rp_evidence ORDER BY id DESC LIMIT 10') or {}
    notify(src, 'Asservaten: ' .. #rows)
    for _, r in ipairs(rows) do notify(src, '#' .. r.id .. ' ' .. r.label) end
end, false)
RegisterCommand('anklage', function(src, args)
    if jobOf(src) ~= 'police' then notify(src, 'Nur Polizei.', 'error') return end
    local target = tonumber(args[1]) or 0; table.remove(args, 1)
    local tc = cid(target); if not tc then notify(src, '/anklage ID VORWURF', 'error') return end
    local id = MySQL.insert.await('INSERT INTO rp_court_cases (defendant_citizenid, charge, hearing_at) VALUES (?, ?, DATE_ADD(NOW(), INTERVAL 1 DAY))',
        { tc, table.concat(args, ' ') })
    notify(src, 'Gerichtsfall #' .. id .. ' angelegt, Termin morgen.', 'success')
    notify(target, 'Anklage erhoben. Gerichtstermin morgen am Amtsgericht Eisenach.', 'warning')
end, false)
RegisterCommand('urteil', function(src, args)
    if jobOf(src) ~= 'richter' then notify(src, 'Nur Richter.', 'error') return end
    local caseId = tonumber(args[1]) or 0; table.remove(args, 1)
    MySQL.update.await("UPDATE rp_court_cases SET verdict = ?, judge_citizenid = ?, status = 'geschlossen' WHERE id = ?",
        { table.concat(args, ' '), cid(src), caseId })
    notify(src, 'Urteil gespeichert.', 'success')
end, false)
RegisterCommand('haft', function(src, args)
    if jobOf(src) ~= 'police' then notify(src, 'Nur Polizei.', 'error') return end
    local target = tonumber(args[1]) or 0; local minutes = tonumber(args[2]) or 15; local bail = tonumber(args[3]) or 0
    local tc = cid(target); if not tc then notify(src, '/haft ID MINUTEN KAUTION', 'error') return end
    MySQL.insert.await('INSERT INTO rp_jail (citizenid, reason, minutes, bail) VALUES (?, ?, ?, ?)', { tc, 'Polizeihaft', minutes, bail })
    MySQL.update.await('UPDATE rp_warrants SET active = 0 WHERE citizenid = ?', { tc })
    TriggerClientEvent('polizei:waypoint', target, Config.Jail.x, Config.Jail.y)
    local ped = GetPlayerPed(target)
    if ped ~= 0 then SetEntityCoords(ped, Config.Jail.x, Config.Jail.y, Config.Jail.z, false, false, false, false) end
    notify(target, 'Haft: ' .. minutes .. ' Minuten. Kaution: ' .. euro(bail) .. ' (/kaution)', 'warning')
    notify(src, 'Inhaftiert.', 'success')
end, false)
RegisterCommand('kaution', function(src)
    local citizenid = cid(src); if not citizenid then return end
    local row = MySQL.single.await('SELECT * FROM rp_jail WHERE citizenid = ? AND released_at IS NULL ORDER BY id DESC LIMIT 1', { citizenid })
    if not row then notify(src, 'Du bist nicht in Haft.') return end
    if tonumber(row.bail) <= 0 then notify(src, 'Keine Kaution moeglich.', 'error') return end
    if removeMoney(citizenid, 'balance', tonumber(row.bail), 'Kaution') then
        MySQL.update.await('UPDATE rp_jail SET released_at = CURRENT_TIMESTAMP WHERE id = ?', { row.id })
        SetEntityCoords(GetPlayerPed(src), 441.0, -981.0, 30.7, false, false, false, false)
        notify(src, 'Kaution bezahlt, du bist frei.', 'success')
    else notify(src, 'Kaution: ' .. euro(row.bail), 'error') end
end, false)


