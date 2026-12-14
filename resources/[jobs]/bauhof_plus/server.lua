-- Eisenach RP v26 Bauhof Plus: Bauhof-Job (jobcenter), Buerger melden
-- Strassenschaeden, Bauhof-Spieler im Dienst reparieren vor Ort (kein NPC),
-- Winterdienst und Material. Alles SQL, serverseitig geprueft, nur
-- Spielgeld, 100% Selfmade.
local TITLE = 'Bauhof Eisenach RP'

local function cid(src)
    local ok, p = pcall(function() return exports.qbx_core:GetPlayer(src) end)
    if ok and p and p.PlayerData then return p.PlayerData.citizenid end
    return nil
end
local function notify(src, msg, typ)
    if src == 0 then print(('[%s] %s'):format(TITLE, msg)) return end
    TriggerClientEvent('ox_lib:notify', src, { title = TITLE, description = msg, type = typ or 'inform' })
end
local function setting(key, fallback)
    local ok, v = pcall(function() return exports.datenbank:GetSetting(key) end)
    if ok and tonumber(v) then return tonumber(v) end
    return fallback
end
local function charName(c)
    if not c then return '?' end
    local r = MySQL.single.await(
        'SELECT firstname, lastname FROM rp_characters WHERE citizenid = ?', { c })
    if r then return ((r.firstname or '?') .. ' ' .. (r.lastname or '')):gsub('%s+$', '') end
    return c
end
local function jobOf(src)
    local c = cid(src)
    local ch = c and MySQL.single.await(
        'SELECT job, job_grade FROM rp_characters WHERE citizenid = ?', { c })
    return ch and ch.job or 'arbeitslos', ch and tonumber(ch.job_grade) or 0
end
local function isBauhofOnDuty(src)
    local c = cid(src)
    if not c or jobOf(src) ~= 'bauhof' then return false end
    local pj = MySQL.single.await(
        'SELECT on_duty FROM rp_player_jobs WHERE citizenid = ? AND job = ?', { c, 'bauhof' })
    return pj ~= nil and tonumber(pj.on_duty) == 1
end
local function srcOf(c)
    for _, s in ipairs(GetPlayers()) do
        local src = tonumber(s)
        if src and cid(src) == c then return src end
    end
    return nil
end
local function workersOnDuty()
    local out = {}
    for _, s in ipairs(GetPlayers()) do
        local src = tonumber(s)
        if src and isBauhofOnDuty(src) then out[#out + 1] = src end
    end
    return out
end
local function nearestPlace(src)
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then return nil end
    local pos = GetEntityCoords(ped)
    local rows = MySQL.query.await(
        'SELECT * FROM rp_bauhof_places WHERE active = 1 ORDER BY sort_order') or {}
    local best, bestDist = nil, nil
    for _, r in ipairs(rows) do
        local dist = #(pos - vector3(tonumber(r.x) or 0.0, tonumber(r.y) or 0.0, tonumber(r.z) or 0.0))
        if not bestDist or dist < bestDist then best, bestDist = r, dist end
    end
    if best and bestDist <= (tonumber(best.radius) or setting('bauhof_place_distance', 25)) then
        return best
    end
    return nil
end
local function payout(c, amount, reason)
    amount = math.max(0, math.floor(tonumber(amount) or 0))
    if amount > 0 then
        pcall(function() return exports.core:AddMoney(c, 'cash', amount, reason) end)
    end
    return amount
end
local function giveItem(src, item)
    if not item or item == '' then return true end
    -- Gewichtsbeschraenkung Inventar (v24) respektieren.
    local okCarry, can = pcall(function() return exports.inventar:CanCarry(src, item, 1) end)
    if okCarry and can == false then return false end
    local ok, result = pcall(function() return exports.ox_inventory:AddItem(src, item, 1) end)
    return ok and result ~= false
end
local function addLog(c, action, detail, amount)
    return MySQL.insert.await([[
        INSERT INTO rp_bauhof_log (citizenid, action, detail, amount)
        VALUES (?, ?, ?, ?)]], { c, action, detail or '', amount or 0 })
end
local function cooldownMinutesLeft(c, action, minutes)
    minutes = math.max(0, math.floor(tonumber(minutes) or 0))
    if minutes <= 0 then return 0 end
    local last = MySQL.single.await([[
        SELECT TIMESTAMPDIFF(MINUTE, MAX(created_at), NOW()) AS m
        FROM rp_bauhof_log WHERE citizenid = ? AND action = ?]], { c, action })
    if last and last.m and tonumber(last.m) < minutes then
        return minutes - tonumber(last.m)
    end
    return 0
end
local function factionAdd(amount)
    amount = math.floor(tonumber(amount) or 0)
    if amount == 0 then return end
    MySQL.insert.await([[
        INSERT INTO rp_bauhof_balance (faction_key, balance) VALUES ('bauhof', ?)
        ON DUPLICATE KEY UPDATE balance = balance + VALUES(balance)]], { amount })
end
local function showMenu(src)
    local place = nearestPlace(src)
    TriggerClientEvent('bauhof_plus:menu', src, {
        place = place and place.label or 'Eisenach / Gotha',
        near = place ~= nil,
    })
end

RegisterCommand('bauhof', function(src) showMenu(src) end, false)

RegisterCommand('strassenschaden', function(src, args)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    local key = args and args[1] and tostring(args[1]):lower() or nil
    if not key then
        local rows = MySQL.query.await(
            'SELECT * FROM rp_bauhof_report_types WHERE active = 1 ORDER BY sort_order') or {}
        for _, r in ipairs(rows) do
            notify(src, ('Art %s: %s, Belohnung %d Euro Spielgeld. Melden: /strassenschaden %s TEXT')
                :format(r.type_key, r.label, r.reward, r.type_key))
        end
        return
    end
    local reportType = MySQL.single.await(
        'SELECT * FROM rp_bauhof_report_types WHERE type_key = ? AND active = 1', { key })
    if not reportType then notify(src, 'Art nicht gefunden. Liste: /strassenschaden', 'error') return end
    local textParts = {}
    for i = 2, #(args or {}) do textParts[#textParts + 1] = args[i] end
    local text = table.concat(textParts, ' ')
    if text == '' then text = reportType.label end
    local left = cooldownMinutesLeft(c, 'meldung', setting('bauhof_report_cooldown_minutes', 10))
    if left > 0 then
        notify(src, ('Schaden schon gemeldet. Naechste Meldung in %d Minute(n).'):format(left), 'error')
        return
    end
    local maxOpen = math.max(1, math.floor(setting('bauhof_report_max_open', 3)))
    local open = MySQL.single.await([[
        SELECT COUNT(*) AS n FROM rp_bauhof_reports
        WHERE citizenid = ? AND status IN ('offen', 'angenommen')]], { c })
    if open and tonumber(open.n) >= maxOpen then
        notify(src, ('Maximal %d offene Meldungen.'):format(maxOpen), 'error') return
    end
    local ped = GetPlayerPed(src)
    local pos = ped ~= 0 and GetEntityCoords(ped) or vector3(0.0, 0.0, 0.0)
    local id = MySQL.insert.await([[
        INSERT INTO rp_bauhof_reports
            (citizenid, report_type, description, status, reward, x, y, z)
        VALUES (?, ?, ?, 'offen', ?, ?, ?, ?)]],
        { c, key, text:sub(1, 255), reportType.reward, pos.x, pos.y, pos.z })
    local callId = MySQL.insert.await([[
        INSERT INTO rp_dispatch_calls
            (agency, caller_citizenid, description, priority, x, y, z, status)
        VALUES ('bauhof', ?, ?, 3, ?, ?, ?, 'offen')]],
        { c, ('Bauhof-Meldung #%d %s: %s'):format(id or 0, reportType.label, text:sub(1, 160)),
          pos.x, pos.y, pos.z })
    if id and callId then
        MySQL.update.await('UPDATE rp_bauhof_reports SET dispatch_call_id = ? WHERE id = ?',
            { callId, id })
    end
    giveItem(src, 'bauhof_meldezettel')
    addLog(c, 'meldung', key, 0)
    local workers = workersOnDuty()
    for _, workerSrc in ipairs(workers) do
        notify(workerSrc, ('Neue Bauhof-Meldung #%d %s von %s: %s. Queue: /bauhofqueue')
            :format(id or 0, reportType.label, charName(c), text:sub(1, 120)), 'inform')
    end
    if #workers == 0 then
        notify(src, ('Meldung #%d gespeichert. Kein Bauhof-Spieler im Dienst, sie bleibt in der Warteschlange.')
            :format(id or 0), 'inform')
    else
        notify(src, ('Meldung #%d gemeldet, Bauhof im Dienst wurde informiert.'):format(id or 0), 'success')
    end
end, false)

RegisterCommand('meinebauhofmeldungen', function(src)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    local rows = MySQL.query.await([[
        SELECT r.id, r.report_type, r.description, r.status, r.reward, t.label
        FROM rp_bauhof_reports r
        LEFT JOIN rp_bauhof_report_types t ON t.type_key = r.report_type
        WHERE r.citizenid = ? ORDER BY r.id DESC LIMIT 20]], { c }) or {}
    TriggerClientEvent('bauhof_plus:reports', src, rows)
end, false)

RegisterCommand('bauhofmaterial', function(src)
    local c = cid(src)
    if not isBauhofOnDuty(src) then
        notify(src, 'Nur Bauhof-Spieler im Dienst. Job: /jobcenter, Dienst: /dienst', 'error') return
    end
    local place = nearestPlace(src)
    if not place then
        notify(src, 'Material nur am Bauhof Eisenach/Gotha abholen.', 'error') return
    end
    local left = cooldownMinutesLeft(c, 'material', setting('bauhof_material_cooldown_minutes', 30))
    if left > 0 then
        notify(src, ('Material schon abgeholt. Naechstes in %d Minute(n).'):format(left), 'error') return
    end
    if not giveItem(src, 'bauhof_material') then
        notify(src, 'Inventar zu schwer oder voll (Gewichtsbeschraenkung).', 'error') return
    end
    giveItem(src, 'bauhof_ausweis')
    addLog(c, 'material', place.label, 0)
    notify(src, ('Material am %s abgeholt. Queue: /bauhofqueue'):format(place.label), 'success')
end, false)

RegisterCommand('bauhofqueue', function(src)
    if not isBauhofOnDuty(src) then
        notify(src, 'Nur Bauhof-Spieler im Dienst. Job: /jobcenter, Dienst: /dienst', 'error') return
    end
    local rows = MySQL.query.await([[
        SELECT r.id, r.citizenid, r.report_type, r.description, r.status, r.reward, t.label
        FROM rp_bauhof_reports r
        LEFT JOIN rp_bauhof_report_types t ON t.type_key = r.report_type
        WHERE r.status IN ('offen', 'angenommen') ORDER BY r.id ASC LIMIT 20]]) or {}
    for _, r in ipairs(rows) do r.reporter_name = charName(r.citizenid) end
    TriggerClientEvent('bauhof_plus:queue', src, rows)
end, false)

RegisterCommand('bauhofannehmen', function(src, args)
    local c = cid(src)
    if not isBauhofOnDuty(src) then notify(src, 'Nur Bauhof-Spieler im Dienst.', 'error') return end
    local id = args and tonumber(args[1]) or nil
    if not id then notify(src, 'Bitte Meldungs-ID angeben: /bauhofannehmen ID', 'error') return end
    local changed = MySQL.update.await([[
        UPDATE rp_bauhof_reports
        SET status = 'angenommen', worker_citizenid = ?, accepted_at = NOW()
        WHERE id = ? AND status = 'offen']], { c, id })
    if not changed or changed == 0 then
        notify(src, 'Keine offene Meldung mit dieser ID.', 'error') return
    end
    local report = MySQL.single.await(
        'SELECT citizenid FROM rp_bauhof_reports WHERE id = ?', { id })
    local reporterSrc = report and srcOf(report.citizenid) or nil
    if reporterSrc then
        notify(reporterSrc, ('Bauhof hat deine Meldung #%d angenommen und kommt vor Ort.'):format(id), 'success')
    end
    notify(src, ('Meldung #%d angenommen. Vor Ort reparieren: /bauhofreparieren %d'):format(id, id), 'success')
end, false)

RegisterCommand('bauhofreparieren', function(src, args)
    local c = cid(src)
    if not isBauhofOnDuty(src) then notify(src, 'Nur Bauhof-Spieler im Dienst.', 'error') return end
    local id = args and tonumber(args[1]) or nil
    if not id then notify(src, 'Bitte Meldungs-ID angeben: /bauhofreparieren ID', 'error') return end
    local report = MySQL.single.await([[
        SELECT * FROM rp_bauhof_reports
        WHERE id = ? AND status IN ('offen', 'angenommen')]], { id })
    if not report then notify(src, 'Keine offene Meldung mit dieser ID.', 'error') return end
    if report.worker_citizenid and report.worker_citizenid ~= c then
        notify(src, 'Diese Meldung hat ein anderer Bauhof-Spieler angenommen.', 'error') return
    end
    local ped = GetPlayerPed(src)
    local pos = ped ~= 0 and GetEntityCoords(ped) or vector3(0.0, 0.0, 0.0)
    local dist = #(pos - vector3(tonumber(report.x) or 0.0, tonumber(report.y) or 0.0,
        tonumber(report.z) or 0.0))
    local maxDist = setting('bauhof_repair_distance', 25)
    if dist > maxDist then
        notify(src, ('Du musst vor Ort sein (%.0f m entfernt, max. %.0f m).'):format(dist, maxDist), 'error')
        return
    end
    local changed = MySQL.update.await([[
        UPDATE rp_bauhof_reports
        SET status = 'erledigt', worker_citizenid = ?, completed_at = NOW()
        WHERE id = ? AND status IN ('offen', 'angenommen')]], { c, id })
    if not changed or changed == 0 then
        notify(src, 'Meldung wurde schon erledigt.', 'error') return
    end
    if report.dispatch_call_id then
        MySQL.update.await(
            "UPDATE rp_dispatch_calls SET status = 'erledigt' WHERE id = ?",
            { report.dispatch_call_id })
    end
    local reward = math.max(0, math.floor(tonumber(report.reward) or 0))
    local sharePercent = math.min(100, math.max(0,
        math.floor(setting('bauhof_worker_share_percent', 50))))
    local workerAmount = payout(c, math.floor(reward * sharePercent / 100), 'bauhof_reparatur')
    factionAdd(reward - workerAmount)
    giveItem(src, 'bauhof_ausweis')
    addLog(c, 'reparatur', tostring(id), workerAmount)
    local reporterSrc = srcOf(report.citizenid)
    if reporterSrc then
        notify(reporterSrc, ('Deine Bauhof-Meldung #%d wurde erledigt.'):format(id), 'success')
    end
    notify(src, ('Meldung #%d erledigt. Anteil: %d Euro Spielgeld, Rest Bauhof-Konto.')
        :format(id, workerAmount), 'success')
end, false)

RegisterCommand('winterdienst', function(src)
    local c = cid(src)
    if not isBauhofOnDuty(src) then notify(src, 'Nur Bauhof-Spieler im Dienst.', 'error') return end
    local left = cooldownMinutesLeft(c, 'winterdienst', setting('bauhof_winter_cooldown_minutes', 30))
    if left > 0 then
        notify(src, ('Winterdienst schon gefahren. Naechster in %d Minute(n).'):format(left), 'error') return
    end
    local reward = math.max(0, math.floor(setting('bauhof_winter_reward', 80)))
    local sharePercent = math.min(100, math.max(0,
        math.floor(setting('bauhof_worker_share_percent', 50))))
    local workerAmount = payout(c, math.floor(reward * sharePercent / 100), 'bauhof_winterdienst')
    factionAdd(reward - workerAmount)
    giveItem(src, 'streusalz')
    addLog(c, 'winterdienst', 'Streuen/Raeumen', workerAmount)
    notify(src, ('Winterdienst erledigt. Anteil: %d Euro Spielgeld, Rest Bauhof-Konto.')
        :format(workerAmount), 'success')
end, false)

RegisterCommand('bauhofbilanz', function(src)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    local reports = MySQL.single.await([[
        SELECT COUNT(*) AS n FROM rp_bauhof_reports WHERE citizenid = ?]], { c })
    local done = MySQL.single.await([[
        SELECT COUNT(*) AS n FROM rp_bauhof_reports
        WHERE worker_citizenid = ? AND status = 'erledigt']], { c })
    local earned = MySQL.single.await([[
        SELECT COALESCE(SUM(amount), 0) AS total FROM rp_bauhof_log
        WHERE citizenid = ? AND action IN ('reparatur', 'winterdienst')]], { c })
    notify(src, ('Bauhof-Bilanz: %d Meldungen, %d Reparaturen, verdient %d Euro Spielgeld. Menue: /bauhof')
        :format(reports and tonumber(reports.n) or 0,
            done and tonumber(done.n) or 0,
            earned and tonumber(earned.total) or 0))
    if jobOf(src) == 'bauhof' then
        local balance = MySQL.single.await(
            "SELECT balance FROM rp_bauhof_balance WHERE faction_key = 'bauhof'")
        notify(src, ('Bauhof-Konto: %d Euro Spielgeld. Queue: /bauhofqueue')
            :format(balance and tonumber(balance.balance) or 0))
    end
end, false)
