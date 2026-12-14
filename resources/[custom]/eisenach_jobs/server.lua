-- Spieldaten aus SQL (eisenach_db-Cache), Reload per /dbreload
CreateThread(function() while not exports.eisenach_db:IsReady() do Wait(100) end Config = exports.eisenach_db:GetConfig('eisenach_jobs') end)
AddEventHandler('eisenach_db:reloaded', function() Config = exports.eisenach_db:GetConfig('eisenach_jobs') end)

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
local function setJob(src, job, grade)
    local citizenid = cid(src); if not citizenid then return false end
    MySQL.update.await('UPDATE rp_characters SET job = ?, job_grade = ? WHERE citizenid = ?', { job, grade, citizenid })
    MySQL.insert.await('INSERT INTO rp_player_jobs (citizenid, job, grade) VALUES (?, ?, ?) ON DUPLICATE KEY UPDATE grade = VALUES(grade)', { citizenid, job, grade })
    pcall(function() exports.qbx_core:SetJob(src, job, grade) end)
    return true
end
exports('SetJob', setJob)
RegisterCommand('arbeitsagentur', function(src)
    local rows = MySQL.query.await('SELECT name, label FROM rp_jobs WHERE whitelist = 0 AND name != ?', { 'arbeitslos' }) or {}
    TriggerClientEvent('eisenach_jobs:menu', src, rows)
end, false)
RegisterNetEvent('eisenach_jobs:take', function(job)
    local src = source
    local row = MySQL.single.await('SELECT * FROM rp_jobs WHERE name = ? AND whitelist = 0', { job })
    if not row then notify(src, 'Dieser Job ist nur ueber Bewerbung/Boss moeglich.', 'error') return end
    setJob(src, job, 0)
    notify(src, 'Neuer Job: ' .. row.label .. '. Dienst mit /dienst starten.', 'success')
    log('job', cid(src), 'Job angenommen: ' .. job)
end)
RegisterCommand('kuendigen', function(src)
    setJob(src, 'arbeitslos', 0); notify(src, 'Gekuendigt. Du bist jetzt arbeitslos.')
end, false)
RegisterCommand('dienst', function(src)
    local citizenid = cid(src); local job, grade = jobOf(src)
    if not citizenid or job == 'arbeitslos' then notify(src, 'Du hast keinen Job. Arbeitsagentur hilft.', 'error') return end
    local row = MySQL.single.await('SELECT * FROM rp_jobs WHERE name = ?', { job })
    local pj = MySQL.single.await('SELECT * FROM rp_player_jobs WHERE citizenid = ? AND job = ?', { citizenid, job })
    local onDuty = pj and pj.on_duty == 1
    if not onDuty and row and not near(src, row.duty_x, row.duty_y, row.duty_z, 25.0) then
        notify(src, 'Dienstbeginn nur am Arbeitsort: ' .. row.label, 'error') return
    end
    MySQL.insert.await('INSERT INTO rp_player_jobs (citizenid, job, grade, on_duty, duty_since) VALUES (?, ?, ?, ?, CURRENT_TIMESTAMP) ON DUPLICATE KEY UPDATE on_duty = VALUES(on_duty), duty_since = CURRENT_TIMESTAMP',
        { citizenid, job, grade, onDuty and 0 or 1 })
    pcall(function() exports.qbx_core:SetJobDuty(src, not onDuty) end)
    if not onDuty and job == 'opel' then
        MySQL.insert.await([[INSERT INTO rp_production_progress (citizenid, job, shift_started_at)
            VALUES (?, 'opel', CURRENT_TIMESTAMP)
            ON DUPLICATE KEY UPDATE shift_vehicles = 0, shift_earnings = 0,
            shift_bonus_paid = 0, shift_started_at = CURRENT_TIMESTAMP]], { citizenid })
    end
    notify(src, onDuty and 'Dienst beendet. Schoenen Feierabend!'
        or (job == 'opel' and 'Dienst begonnen. Produktionskette mit /opel.' or 'Dienst begonnen. Aufgabe mit /arbeit.'), 'success')
end, false)
RegisterCommand('arbeit', function(src)
    local citizenid = cid(src); local job, grade = jobOf(src)
    if job == 'opel' then TriggerEvent('eisenach_jobs:opelMenu', src) return end
    local task = Config.Tasks[job]
    if not citizenid or not task then notify(src, 'Keine Aufgabe fuer deinen Job.', 'error') return end
    local pj = MySQL.single.await('SELECT on_duty FROM rp_player_jobs WHERE citizenid = ? AND job = ?', { citizenid, job })
    if not pj or pj.on_duty ~= 1 then notify(src, 'Erst Dienst beginnen: /dienst', 'error') return end
    if not cooldown(src, 'arbeit', Config.TaskCooldownSec) then notify(src, 'Aufgabe laeuft noch / kurz warten.', 'warning') return end
    local bonus = 1 + grade * 0.10
    local reward = math.floor(task.reward * bonus)
    addMoney(citizenid, 'balance', reward, 'Aufgabe: ' .. task.label)
    pcall(function() exports.eisenach_player:AddSkillXp(citizenid, task.skill, 10) end)
    notify(src, task.label .. ' erledigt: +' .. euro(reward) .. ' aufs Konto.', 'success')
end, false)
RegisterCommand('jobhilfe', function(src)
    local job, grade = jobOf(src)
    local g = MySQL.single.await('SELECT label, salary_hour FROM rp_job_grades WHERE job = ? AND grade = ?', { job, grade })
    notify(src, ('Job: %s | Rang: %s | Gehalt: %s/Std. | /dienst /arbeit /kuendigen' .. (job == 'opel' and ' /opel /schichtziel' or '')):format(job, g and g.label or '-', g and euro(g.salary_hour) or '-'))
end, false)
-- Gehalt alle 15 Minuten anteilig, nur im Dienst (SQL)
CreateThread(function()
    while true do
        Wait((Config.SalaryTickMinutes or 15) * 60000)
        local rows = MySQL.query.await([[SELECT pj.citizenid, pj.job, pj.grade, g.salary_hour FROM rp_player_jobs pj
            JOIN rp_job_grades g ON g.job = pj.job AND g.grade = pj.grade WHERE pj.on_duty = 1]]) or {}
        for _, r in ipairs(rows) do
            local pay = math.floor(tonumber(r.salary_hour) * Config.SalaryTickMinutes / 60 * 100) / 100
            addMoney(r.citizenid, 'balance', pay, 'Gehalt ' .. r.job)
            MySQL.update.await('UPDATE rp_player_jobs SET total_minutes = total_minutes + ? WHERE citizenid = ? AND job = ?',
                { Config.SalaryTickMinutes, r.citizenid, r.job })
        end
    end
end)
-- Boss: einstellen/entlassen/Rang (nur Leitungs-Rang, SQL)
local function isBoss(src)
    local job, grade = jobOf(src)
    local g = MySQL.single.await('SELECT is_boss FROM rp_job_grades WHERE job = ? AND grade = ?', { job, grade })
    return g and g.is_boss == 1, job
end
RegisterCommand('bossmenu', function(src)
    local boss, job = isBoss(src)
    if not boss then notify(src, 'Nur fuer die Leitung.', 'error') return end
    local rows = MySQL.query.await('SELECT citizenid, firstname, lastname, job_grade FROM rp_characters WHERE job = ?', { job }) or {}
    notify(src, 'Mitarbeiter (' .. job .. '): ' .. #rows .. '. /einstellen ID, /entlassen ID, /rang ID STUFE')
    for _, r in ipairs(rows) do notify(src, r.firstname .. ' ' .. r.lastname .. ' - Rang ' .. r.job_grade) end
end, false)
RegisterCommand('einstellen', function(src, args)
    local boss, job = isBoss(src); local target = tonumber(args[1]) or 0
    if not boss or not cid(target) then notify(src, 'Nur Leitung / Ziel ungueltig.', 'error') return end
    setJob(target, job, 0); notify(src, 'Eingestellt.', 'success'); notify(target, 'Du wurdest eingestellt: ' .. job, 'success')
end, false)
RegisterCommand('entlassen', function(src, args)
    local boss, job = isBoss(src); local target = tonumber(args[1]) or 0
    local tjob = jobOf(target)
    if not boss or tjob ~= job then notify(src, 'Nur eigene Mitarbeiter.', 'error') return end
    setJob(target, 'arbeitslos', 0); notify(src, 'Entlassen.', 'success')
end, false)
RegisterCommand('rang', function(src, args)
    local boss, job = isBoss(src); local target = tonumber(args[1]) or 0; local grade = tonumber(args[2]) or 0
    local exists = MySQL.single.await('SELECT * FROM rp_job_grades WHERE job = ? AND grade = ?', { job, grade })
    if not boss or not exists or jobOf(target) ~= job then notify(src, 'Ungueltig.', 'error') return end
    setJob(target, job, grade); notify(src, 'Rang gesetzt.', 'success'); notify(target, 'Neuer Rang: ' .. exists.label, 'success')
end, false)
-- Polizei/Rettung Spezial
RegisterCommand('busgeld', function(src, args)
    local job = jobOf(src); local target = tonumber(args[1]) or 0; local amount = tonumber(args[2]) or 0
    table.remove(args, 1); table.remove(args, 1)
    if job ~= 'police' or not cid(target) or amount < (Config.FineMin or 10) or amount > (Config.FineMax or 2500) then notify(src, '/busgeld ID BETRAG GRUND (' .. (Config.FineMin or 10) .. '-' .. (Config.FineMax or 2500) .. ', Katalog: rp_fines_catalog)', 'error') return end
    MySQL.insert.await('INSERT INTO rp_fines (citizenid, amount, reason, issued_by) VALUES (?, ?, ?, ?)',
        { cid(target), amount, table.concat(args, ' '), cid(src) })
    notify(src, 'Bussgeld ausgestellt: ' .. euro(amount), 'success')
    notify(target, 'Bussgeld: ' .. euro(amount) .. '. Zahlen mit /bussgeldzahlen', 'warning')
end, false)
RegisterCommand('bussgeldzahlen', function(src)
    local citizenid = cid(src); if not citizenid then return end
    local fine = MySQL.single.await('SELECT * FROM rp_fines WHERE citizenid = ? AND paid_at IS NULL ORDER BY id LIMIT 1', { citizenid })
    if not fine then notify(src, 'Keine offenen Bussgelder.') return end
    if removeMoney(citizenid, 'balance', tonumber(fine.amount), 'Bussgeld') then
        MySQL.update.await('UPDATE rp_fines SET paid_at = CURRENT_TIMESTAMP WHERE id = ?', { fine.id })
        notify(src, 'Bussgeld bezahlt: ' .. euro(fine.amount), 'success')
    else notify(src, 'Nicht genug Guthaben.', 'error') end
end, false)
RegisterCommand('heilen', function(src, args)
    local job = jobOf(src); local target = tonumber(args[1]) or src
    if job ~= 'ambulance' then notify(src, 'Nur Rettungsdienst.', 'error') return end
    if not cooldown(src, 'heilen', 30) then return end
    TriggerClientEvent('eisenach_jobs:heal', target)
    if target ~= src then
        local citizenid = cid(src)
        if citizenid then pcall(function() exports.eisenach_wirtschaft:AddDailyProgress(citizenid, 'hilfe', 1) end) end
    end
    notify(src, 'Behandlung durchgefuehrt.', 'success')
end, false)


-- Opel-Werk: Produktionskette (Stationen/Fortschritt komplett in SQL)
local pendingStation = {}
local function opelStations() return Config and Config.OpelStations or {} end
local function stationByOrder(order)
    for _, st in ipairs(opelStations()) do if st.order == order then return st end end
    return nil
end
local function opelProgress(citizenid)
    local row = MySQL.single.await('SELECT * FROM rp_production_progress WHERE citizenid = ? AND job = ?', { citizenid, 'opel' })
    if not row then
        MySQL.insert.await('INSERT INTO rp_production_progress (citizenid, job) VALUES (?, ?)', { citizenid, 'opel' })
        row = MySQL.single.await('SELECT * FROM rp_production_progress WHERE citizenid = ? AND job = ?', { citizenid, 'opel' })
    end
    return row
end
local function opelDuty(src)
    local citizenid = cid(src); local job, grade = jobOf(src)
    if not citizenid or job ~= 'opel' then return nil end
    local pj = MySQL.single.await('SELECT on_duty FROM rp_player_jobs WHERE citizenid = ? AND job = ?', { citizenid, 'opel' })
    if not pj or pj.on_duty ~= 1 then return nil end
    return citizenid, grade
end
local function sendOpelMenu(src)
    local citizenid, grade = opelDuty(src)
    if not citizenid then notify(src, 'Nur im Dienst im Opel-Werk: Job annehmen und /dienst am Werk.', 'error') return end
    local prog = opelProgress(citizenid)
    local boss = isBoss(src)
    local team = nil
    if boss then
        team = MySQL.query.await([[SELECT c.firstname, c.lastname, p.shift_vehicles, p.vehicles_completed,
            p.defects, p.current_step FROM rp_production_progress p
            LEFT JOIN rp_characters c ON c.citizenid = p.citizenid
            WHERE p.job = 'opel' ORDER BY p.shift_vehicles DESC LIMIT 15]]) or {}
    end
    TriggerClientEvent('eisenach_jobs:opelMenu', src, {
        stations = opelStations(), step = prog.current_step, grade = grade,
        vehicles = prog.vehicles_completed, shiftVehicles = prog.shift_vehicles,
        shiftEarnings = tonumber(prog.shift_earnings) or 0, defects = prog.defects,
        quality = prog.stations_completed > 0 and math.floor(prog.quality_sum / prog.stations_completed) or 100,
        goal = Config.OpelShiftGoal or 3, bonus = Config.OpelShiftBonus or 0,
        bonusPaid = prog.shift_bonus_paid == 1, boss = boss, team = team,
    })
end
AddEventHandler('eisenach_jobs:opelMenu', sendOpelMenu)
RegisterCommand('opel', sendOpelMenu, false)
RegisterCommand('produktion', sendOpelMenu, false)
RegisterCommand('opelstatus', function(src)
    local citizenid = opelDuty(src)
    if not citizenid then notify(src, 'Nur im Dienst im Opel-Werk.', 'error') return end
    local prog = opelProgress(citizenid)
    local st = stationByOrder(prog.current_step)
    notify(src, ('Naechste Station: %s | Fahrzeuge gesamt: %d | Schicht: %d/%d | Ausschuss: %d')
        :format(st and st.label or '-', prog.vehicles_completed, prog.shift_vehicles,
            Config.OpelShiftGoal or 3, prog.defects))
    if st then TriggerClientEvent('eisenach_jobs:waypoint', src, st.x, st.y, st.label) end
end, false)
RegisterCommand('schichtziel', function(src)
    local citizenid = opelDuty(src)
    if not citizenid then notify(src, 'Nur im Dienst im Opel-Werk.', 'error') return end
    local prog = opelProgress(citizenid)
    notify(src, ('Schichtziel: %d/%d Fahrzeuge | Bonus: %s %s | Schichtverdienst: %s')
        :format(prog.shift_vehicles, Config.OpelShiftGoal or 3, euro(Config.OpelShiftBonus or 0),
            prog.shift_bonus_paid == 1 and '(ausgezahlt)' or '(offen)', euro(prog.shift_earnings)))
    if isBoss(src) then
        local rows = MySQL.query.await([[SELECT c.firstname, c.lastname, p.shift_vehicles, p.defects
            FROM rp_production_progress p LEFT JOIN rp_characters c ON c.citizenid = p.citizenid
            WHERE p.job = 'opel' ORDER BY p.shift_vehicles DESC LIMIT 15]]) or {}
        notify(src, 'Werksleiter-Ansicht, Schichtstaende: ' .. #rows)
        for _, r in ipairs(rows) do
            notify(src, (r.firstname or '?') .. ' ' .. (r.lastname or '') .. ': ' .. r.shift_vehicles
                .. ' Fahrzeuge, ' .. r.defects .. ' Ausschuss')
        end
    end
end, false)
RegisterNetEvent('eisenach_jobs:stationStart', function(stationKey)
    local src = source
    local citizenid, grade = opelDuty(src)
    if not citizenid then notify(src, 'Erst Dienst im Opel-Werk beginnen: /dienst', 'error') return end
    local prog = opelProgress(citizenid)
    local st = stationByOrder(prog.current_step)
    if not st then notify(src, 'Keine Station gefunden (sql/05 importiert?).', 'error') return end
    if stationKey and stationKey ~= '' and stationKey ~= st.key then
        notify(src, 'Reihenfolge beachten! Naechste Station: ' .. st.label, 'warning')
        TriggerClientEvent('eisenach_jobs:waypoint', src, st.x, st.y, st.label)
        return
    end
    if grade < st.minGrade then
        notify(src, st.label .. ' braucht Rangstufe ' .. st.minGrade .. ' (du: ' .. grade .. '). Schichtleiter/Werksleiter fragen.', 'error')
        return
    end
    if not near(src, st.x, st.y, st.z, Config.OpelStationDistance or 5.0) then
        notify(src, 'Du musst an der Station sein: ' .. st.label, 'error')
        TriggerClientEvent('eisenach_jobs:waypoint', src, st.x, st.y, st.label)
        return
    end
    if pendingStation[src] then notify(src, 'Station laeuft schon.', 'warning') return end
    pendingStation[src] = { key = st.key, order = st.order, started = os.time() }
    TriggerClientEvent('eisenach_jobs:stationWork', src, st, Config.OpelFinishedModel or 'asea')
end)
RegisterNetEvent('eisenach_jobs:stationDone', function(stationKey, inVehicle)
    local src = source
    local pend = pendingStation[src]
    pendingStation[src] = nil
    local citizenid, grade = opelDuty(src)
    if not citizenid or not pend or pend.key ~= stationKey then return end
    local prog = opelProgress(citizenid)
    local st = stationByOrder(prog.current_step)
    if not st or st.key ~= stationKey then notify(src, 'Station passt nicht zum Fortschritt.', 'error') return end
    if os.time() - pend.started < math.max(0, st.duration - 2) then
        notify(src, 'Zu schnell abgebrochen, Station nicht fertig.', 'warning') return
    end
    if not near(src, st.x, st.y, st.z, (Config.OpelStationDistance or 5.0) + 6.0) then
        notify(src, 'Du bist nicht mehr an der Station: ' .. st.label, 'error') return
    end
    if st.isDelivery and not inVehicle then
        notify(src, 'Fahre das fertige Fahrzeug selbst auf den Auslieferungsplatz.', 'error') return
    end
    local defectChance = math.max(0, st.defectChance - grade * 3)
    local defect = math.random(1, 100) <= defectChance
    local quality = defect and math.random(45, 70) or math.random(85, 100)
    local reward = math.floor(st.reward * (1 + grade * 0.10) * 100) / 100
    if defect then reward = math.floor(reward * (100 - (Config.OpelDefectPenaltyPercent or 50))) / 100 end
    local stations = opelStations()
    local isLast = prog.current_step >= #stations
    local nextStep = isLast and 1 or prog.current_step + 1
    local newStations = prog.stations_completed + 1
    local newQualitySum = prog.quality_sum + quality
    MySQL.update.await([[UPDATE rp_production_progress SET current_step = ?,
        stations_completed = stations_completed + 1, quality_sum = quality_sum + ?,
        defects = defects + ?, shift_earnings = shift_earnings + ?,
        vehicles_completed = vehicles_completed + ?, shift_vehicles = shift_vehicles + ?
        WHERE citizenid = ? AND job = 'opel']],
        { nextStep, quality, defect and 1 or 0, reward, isLast and 1 or 0, isLast and 1 or 0, citizenid })
    MySQL.insert.await('INSERT INTO rp_production_log (citizenid, station_key, quality, defect, reward) VALUES (?, ?, ?, ?, ?)',
        { citizenid, st.key, quality, defect and 1 or 0, reward })
    addMoney(citizenid, 'balance', reward, 'Opel: ' .. st.label)
    pcall(function() exports.eisenach_player:AddSkillXp(citizenid, st.skill, st.xp) end)
    if defect then
        notify(src, st.label .. ': Ausschuss! Qualitaet ' .. quality .. '%, nur ' .. euro(reward) .. '.', 'warning')
    else
        notify(src, st.label .. ' fertig, Qualitaet ' .. quality .. '%: +' .. euro(reward), 'success')
    end
    if isLast then
        local avg = math.floor(newQualitySum / math.max(1, newStations))
        local after = opelProgress(citizenid)
        notify(src, 'Fahrzeug fertig und ausgeliefert! Gesamt: ' .. after.vehicles_completed
            .. ' | Schicht: ' .. after.shift_vehicles .. '/' .. (Config.OpelShiftGoal or 3), 'success')
        pcall(function() exports.eisenach_wirtschaft:AddDailyProgress(citizenid, 'arbeit', 1) end)
        if avg >= (Config.OpelQualityThreshold or 90) and (Config.OpelQualityBonus or 0) > 0 then
            addMoney(citizenid, 'balance', Config.OpelQualityBonus, 'Opel Qualitaetsbonus')
            MySQL.update.await("UPDATE rp_production_progress SET shift_earnings = shift_earnings + ? WHERE citizenid = ? AND job = 'opel'",
                { Config.OpelQualityBonus, citizenid })
            notify(src, 'Qualitaetsbonus (Durchschnitt ' .. avg .. '%): +' .. euro(Config.OpelQualityBonus), 'success')
        end
        if after.shift_vehicles >= (Config.OpelShiftGoal or 3) and after.shift_bonus_paid ~= 1 then
            local changed = MySQL.update.await([[UPDATE rp_production_progress SET shift_bonus_paid = 1,
                shift_earnings = shift_earnings + ? WHERE citizenid = ? AND job = 'opel' AND shift_bonus_paid = 0]],
                { Config.OpelShiftBonus or 0, citizenid })
            if changed and changed > 0 then
                addMoney(citizenid, 'balance', Config.OpelShiftBonus or 0, 'Opel Schichtbonus')
                notify(src, 'Schichtziel erreicht! Schichtbonus: +' .. euro(Config.OpelShiftBonus or 0), 'success')
            end
        end
    end
    local nxt = stationByOrder(nextStep)
    if nxt then TriggerClientEvent('eisenach_jobs:waypoint', src, nxt.x, nxt.y, nxt.label) end
    log('opel', citizenid, st.label .. ' Qualitaet ' .. quality .. (defect and ' Ausschuss' or ''))
end)
AddEventHandler('playerDropped', function() pendingStation[source] = nil end)
