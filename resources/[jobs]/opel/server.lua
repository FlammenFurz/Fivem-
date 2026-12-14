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
    TriggerClientEvent('opel:opelMenu', src, {
        stations = opelStations(), step = prog.current_step, grade = grade,
        vehicles = prog.vehicles_completed, shiftVehicles = prog.shift_vehicles,
        shiftEarnings = tonumber(prog.shift_earnings) or 0, defects = prog.defects,
        quality = prog.stations_completed > 0 and math.floor(prog.quality_sum / prog.stations_completed) or 100,
        goal = Config.OpelShiftGoal or 3, bonus = Config.OpelShiftBonus or 0,
        bonusPaid = prog.shift_bonus_paid == 1, boss = boss, team = team,
    })
end
AddEventHandler('opel:opelMenu', sendOpelMenu)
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
    if st then TriggerClientEvent('opel:waypoint', src, st.x, st.y, st.label) end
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
RegisterNetEvent('opel:stationStart', function(stationKey)
    local src = source
    local citizenid, grade = opelDuty(src)
    if not citizenid then notify(src, 'Erst Dienst im Opel-Werk beginnen: /dienst', 'error') return end
    local prog = opelProgress(citizenid)
    local st = stationByOrder(prog.current_step)
    if not st then notify(src, 'Keine Station gefunden (sql/05 importiert?).', 'error') return end
    if stationKey and stationKey ~= '' and stationKey ~= st.key then
        notify(src, 'Reihenfolge beachten! Naechste Station: ' .. st.label, 'warning')
        TriggerClientEvent('opel:waypoint', src, st.x, st.y, st.label)
        return
    end
    if grade < st.minGrade then
        notify(src, st.label .. ' braucht Rangstufe ' .. st.minGrade .. ' (du: ' .. grade .. '). Schichtleiter/Werksleiter fragen.', 'error')
        return
    end
    if not near(src, st.x, st.y, st.z, Config.OpelStationDistance or 5.0) then
        notify(src, 'Du musst an der Station sein: ' .. st.label, 'error')
        TriggerClientEvent('opel:waypoint', src, st.x, st.y, st.label)
        return
    end
    if pendingStation[src] then notify(src, 'Station laeuft schon.', 'warning') return end
    pendingStation[src] = { key = st.key, order = st.order, started = os.time() }
    TriggerClientEvent('opel:stationWork', src, st, Config.OpelFinishedModel or 'asea')
end)
RegisterNetEvent('opel:stationDone', function(stationKey, inVehicle)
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
    pcall(function() exports.handy:AddSkillXp(citizenid, st.skill, st.xp) end)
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
        pcall(function() exports.firmen:AddDailyProgress(citizenid, 'arbeit', 1) end)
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
    if nxt then TriggerClientEvent('opel:waypoint', src, nxt.x, nxt.y, nxt.label) end
    log('opel', citizenid, st.label .. ' Qualitaet ' .. quality .. (defect and ' Ausschuss' or ''))
end)
AddEventHandler('playerDropped', function() pendingStation[source] = nil end)
