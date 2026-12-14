-- Eisenach RP v28 Ordnungsamt Plus: Ordnungsamt/Verstoesse pruefen als
-- Spieler-Fraktion (nur /fraktion). Melder stellen Meldungen, Ordnungsamt-Spieler
-- im Dienst nehmen an und pruefen vor Ort (kein NPC). Alles SQL,
-- serverseitig geprueft, nur Spielgeld, 100% Selfmade.
local TITLE = 'Ordnungsamt Eisenach RP'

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
local function isOrdnungsamtOnDuty(src)
    local c = cid(src)
    if not c or jobOf(src) ~= 'ordnungsamt' then return false end
    local pj = MySQL.single.await(
        'SELECT on_duty FROM rp_player_jobs WHERE citizenid = ? AND job = ?', { c, 'ordnungsamt' })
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
        if src and isOrdnungsamtOnDuty(src) then out[#out + 1] = src end
    end
    return out
end
local function nearestPlace(src)
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then return nil end
    local pos = GetEntityCoords(ped)
    local rows = MySQL.query.await(
        'SELECT * FROM rp_ordnung_places WHERE active = 1 ORDER BY sort_order') or {}
    local best, bestDist = nil, nil
    for _, r in ipairs(rows) do
        local dist = #(pos - vector3(tonumber(r.x) or 0.0, tonumber(r.y) or 0.0, tonumber(r.z) or 0.0))
        if not bestDist or dist < bestDist then best, bestDist = r, dist end
    end
    if best and bestDist <= (tonumber(best.radius) or setting('ordnung_place_distance', 25)) then
        return best
    end
    return nil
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
        INSERT INTO rp_ordnung_log (citizenid, action, detail, amount)
        VALUES (?, ?, ?, ?)]], { c, action, detail or '', amount or 0 })
end
local function cooldownMinutesLeft(c, action, minutes)
    minutes = math.max(0, math.floor(tonumber(minutes) or 0))
    if minutes <= 0 then return 0 end
    local last = MySQL.single.await([[
        SELECT TIMESTAMPDIFF(MINUTE, MAX(created_at), NOW()) AS m
        FROM rp_ordnung_log WHERE citizenid = ? AND action = ?]], { c, action })
    if last and last.m and tonumber(last.m) < minutes then
        return minutes - tonumber(last.m)
    end
    return 0
end
local function factionAdd(amount)
    amount = math.floor(tonumber(amount) or 0)
    if amount == 0 then return end
    MySQL.insert.await([[
        INSERT INTO rp_ordnung_balance (faction_key, balance) VALUES ('ordnungsamt', ?)
        ON DUPLICATE KEY UPDATE balance = balance + VALUES(balance)]], { amount })
end
local function showMenu(src)
    local place = nearestPlace(src)
    TriggerClientEvent('ordnungsamt_plus:menu', src, {
        place = place and place.label or 'Eisenach / Gotha',
        near = place ~= nil,
    })
end

RegisterCommand('ordnung', function(src) showMenu(src) end, false)
RegisterCommand('ordnungsamt', function(src) showMenu(src) end, false)

RegisterCommand('ordnungmeldung', function(src, args)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    local key = args and args[1] and tostring(args[1]):lower() or nil
    if not key then
        local rows = MySQL.query.await(
            'SELECT * FROM rp_ordnung_report_types WHERE active = 1 ORDER BY sort_order') or {}
        for _, r in ipairs(rows) do
            notify(src, ('Art %s: %s, Verwarnungsgeld %d Euro Spielgeld. Meldung: /ordnungmeldung %s TEXT')
                :format(r.type_key, r.label, r.fine, r.type_key))
        end
        return
    end
    local report = MySQL.single.await(
        'SELECT * FROM rp_ordnung_report_types WHERE type_key = ? AND active = 1', { key })
    if not report then notify(src, 'Art nicht gefunden. Liste: /ordnungmeldung', 'error') return end
    local textParts = {}
    for i = 2, #(args or {}) do textParts[#textParts + 1] = args[i] end
    local text = table.concat(textParts, ' ')
    if text == '' then text = report.label end
    local left = cooldownMinutesLeft(c, 'meldung', setting('ordnung_report_cooldown_minutes', 10))
    if left > 0 then
        notify(src, ('Meldung schon gestellt. Naechste in %d Minute(n).'):format(left), 'error')
        return
    end
    local maxOpen = math.max(1, math.floor(setting('ordnung_report_max_open', 3)))
    local open = MySQL.single.await([[
        SELECT COUNT(*) AS n FROM rp_ordnung_requests
        WHERE citizenid = ? AND status IN ('offen', 'angenommen')]], { c })
    if open and tonumber(open.n) >= maxOpen then
        notify(src, ('Maximal %d offene Ordnungsmeldungen.'):format(maxOpen), 'error') return
    end
    local ped = GetPlayerPed(src)
    local pos = ped ~= 0 and GetEntityCoords(ped) or vector3(0.0, 0.0, 0.0)
    local id = MySQL.insert.await([[
        INSERT INTO rp_ordnung_requests
            (citizenid, report_type, description, status, fine, x, y, z)
        VALUES (?, ?, ?, 'offen', ?, ?, ?, ?)]],
        { c, key, text:sub(1, 255), report.fine, pos.x, pos.y, pos.z })
    local callId = MySQL.insert.await([[
        INSERT INTO rp_dispatch_calls
            (agency, caller_citizenid, description, priority, x, y, z, status)
        VALUES ('ordnung', ?, ?, 3, ?, ?, ?, 'offen')]],
        { c, ('Ordnungsamt-Meldung #%d %s: %s'):format(id or 0, report.label, text:sub(1, 160)),
          pos.x, pos.y, pos.z })
    if id and callId then
        MySQL.update.await('UPDATE rp_ordnung_requests SET dispatch_call_id = ? WHERE id = ?',
            { callId, id })
    end
    giveItem(src, 'ordnung_meldezettel')
    addLog(c, 'meldung', key, 0)
    local workers = workersOnDuty()
    for _, workerSrc in ipairs(workers) do
        notify(workerSrc, ('Neue Ordnungsamtmeldung #%d %s von %s: %s. Queue: /ordnungqueue')
            :format(id or 0, report.label, charName(c), text:sub(1, 120)), 'inform')
    end
    if #workers == 0 then
        notify(src, ('Meldung #%d gespeichert. Kein Ordnungsamt-Spieler im Dienst, sie bleibt in der Warteschlange. Bei Notfall 112.')
            :format(id or 0), 'inform')
    else
        notify(src, ('Meldung #%d gestellt, Ordnungsamt im Dienst wurde informiert.'):format(id or 0), 'success')
    end
end, false)

RegisterCommand('meineordnung', function(src)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    local rows = MySQL.query.await([[
        SELECT r.id, r.report_type, r.description, r.status, r.fine, t.label
        FROM rp_ordnung_requests r
        LEFT JOIN rp_ordnung_report_types t ON t.type_key = r.report_type
        WHERE r.citizenid = ? ORDER BY r.id DESC LIMIT 20]], { c }) or {}
    TriggerClientEvent('ordnungsamt_plus:requests', src, rows)
end, false)

RegisterCommand('ordnungmaterial', function(src)
    local c = cid(src)
    if not isOrdnungsamtOnDuty(src) then
        notify(src, 'Nur Ordnungsamt-Spieler im Dienst. Fraktion: /fraktion, Dienst: /dienst', 'error') return
    end
    local place = nearestPlace(src)
    if not place then
        notify(src, 'Material nur am Ordnungsamt Eisenach/Gotha abholen.', 'error') return
    end
    local left = cooldownMinutesLeft(c, 'material', setting('ordnung_material_cooldown_minutes', 30))
    if left > 0 then
        notify(src, ('Material schon abgeholt. Naechstes in %d Minute(n).'):format(left), 'error') return
    end
    if not giveItem(src, 'knoellchenblock') then
        notify(src, 'Inventar zu schwer oder voll (Gewichtsbeschraenkung).', 'error') return
    end
    giveItem(src, 'ordnungsamt_ausweis')
    addLog(c, 'material', place.label, 0)
    notify(src, ('Knoellchenblock am %s abgeholt. Queue: /ordnungqueue'):format(place.label), 'success')
end, false)

RegisterCommand('ordnungqueue', function(src)
    if not isOrdnungsamtOnDuty(src) then
        notify(src, 'Nur Ordnungsamt-Spieler im Dienst. Fraktion: /fraktion, Dienst: /dienst', 'error') return
    end
    local rows = MySQL.query.await([[
        SELECT r.id, r.citizenid, r.report_type, r.description, r.status, r.fine, t.label
        FROM rp_ordnung_requests r
        LEFT JOIN rp_ordnung_report_types t ON t.type_key = r.report_type
        WHERE r.status IN ('offen', 'angenommen') ORDER BY r.id ASC LIMIT 20]]) or {}
    for _, r in ipairs(rows) do r.reporter_name = charName(r.citizenid) end
    TriggerClientEvent('ordnungsamt_plus:queue', src, rows)
end, false)

RegisterCommand('ordnungannehmen', function(src, args)
    local c = cid(src)
    if not isOrdnungsamtOnDuty(src) then notify(src, 'Nur Ordnungsamt-Spieler im Dienst.', 'error') return end
    local id = args and tonumber(args[1]) or nil
    if not id then notify(src, 'Bitte Meldung-ID angeben: /ordnungannehmen ID', 'error') return end
    local changed = MySQL.update.await([[
        UPDATE rp_ordnung_requests
        SET status = 'angenommen', worker_citizenid = ?, accepted_at = NOW()
        WHERE id = ? AND status = 'offen']], { c, id })
    if not changed or changed == 0 then
        notify(src, 'Keine offene Meldung mit dieser ID.', 'error') return
    end
    local request = MySQL.single.await(
        'SELECT citizenid FROM rp_ordnung_requests WHERE id = ?', { id })
    local reporterSrc = request and srcOf(request.citizenid) or nil
    if reporterSrc then
        notify(reporterSrc, ('Ordnungsamt hat deine Meldung #%d angenommen und kommt vor Ort.'):format(id), 'success')
    end
    notify(src, ('Meldung #%d angenommen. Vor Ort pruefen: /ordnungerledigen %d'):format(id, id), 'success')
end, false)

RegisterCommand('ordnungerledigen', function(src, args)
    local c = cid(src)
    if not isOrdnungsamtOnDuty(src) then notify(src, 'Nur Ordnungsamt-Spieler im Dienst.', 'error') return end
    local id = args and tonumber(args[1]) or nil
    if not id then notify(src, 'Bitte Meldung-ID angeben: /ordnungerledigen ID', 'error') return end
    local request = MySQL.single.await([[
        SELECT * FROM rp_ordnung_requests
        WHERE id = ? AND status IN ('offen', 'angenommen')]], { id })
    if not request then notify(src, 'Keine offene Meldung mit dieser ID.', 'error') return end
    if request.worker_citizenid and request.worker_citizenid ~= c then
        notify(src, 'Diese Meldung hat ein anderer Ordnungsamt-Spieler angenommen.', 'error') return
    end
    local ped = GetPlayerPed(src)
    local pos = ped ~= 0 and GetEntityCoords(ped) or vector3(0.0, 0.0, 0.0)
    local dist = #(pos - vector3(tonumber(request.x) or 0.0, tonumber(request.y) or 0.0,
        tonumber(request.z) or 0.0))
    local maxDist = setting('ordnung_check_distance', 25)
    if dist > maxDist then
        notify(src, ('Du musst vor Ort sein (%.0f m entfernt, max. %.0f m).'):format(dist, maxDist), 'error')
        return
    end
    -- Verwarnungsgeld ist der SQL-Betrag des Verstosses. Auszahlung nur
    -- Spielgeld als Stadt-Praemie: Anteil Ordnungsamt-Spieler, Rest Konto.
    -- Der Melder zahlt nichts.
    local fine = math.max(0, math.floor(tonumber(request.fine) or 0))
    local changed = MySQL.update.await([[
        UPDATE rp_ordnung_requests
        SET status = 'erledigt', worker_citizenid = ?, completed_at = NOW()
        WHERE id = ? AND status IN ('offen', 'angenommen')]], { c, id })
    if not changed or changed == 0 then
        notify(src, 'Meldung wurde schon erledigt.', 'error') return
    end
    if request.dispatch_call_id then
        MySQL.update.await(
            "UPDATE rp_dispatch_calls SET status = 'erledigt' WHERE id = ?",
            { request.dispatch_call_id })
    end
    local sharePercent = math.min(100, math.max(0,
        math.floor(setting('ordnung_worker_share_percent', 50))))
    local workerAmount = math.floor(fine * sharePercent / 100)
    if workerAmount > 0 then
        pcall(function() return exports.core:AddMoney(c, 'balance', workerAmount, 'Ordnungsamt Pruefung Anteil') end)
    end
    factionAdd(fine - workerAmount)
    giveItem(src, 'ordnungsamt_ausweis')
    addLog(c, 'pruefung', tostring(id), workerAmount)
    local reporterSrc = srcOf(request.citizenid)
    if reporterSrc then
        notify(reporterSrc, ('Deine Ordnungsmeldung #%d wurde geprueft und erledigt. Verwarnungsgeld %d Euro Spielgeld.')
            :format(id, fine), 'success')
        giveItem(reporterSrc, 'ordnung_nachweis')
    end
    notify(src, ('Meldung #%d erledigt. Anteil: %d Euro Spielgeld, Rest Ordnungsamt-Konto.')
        :format(id, workerAmount), 'success')
end, false)

RegisterCommand('ordnungbilanz', function(src)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    local requests = MySQL.single.await([[
        SELECT COUNT(*) AS n FROM rp_ordnung_requests WHERE citizenid = ?]], { c })
    local done = MySQL.single.await([[
        SELECT COUNT(*) AS n FROM rp_ordnung_requests
        WHERE worker_citizenid = ? AND status = 'erledigt']], { c })
    local earned = MySQL.single.await([[
        SELECT COALESCE(SUM(amount), 0) AS total FROM rp_ordnung_log
        WHERE citizenid = ? AND action = 'pruefung']], { c })
    notify(src, ('Ordnungsamt-Bilanz: %d Meldungen, %d Pruefungen, verdient %d Euro Spielgeld. Menue: /ordnung')
        :format(requests and tonumber(requests.n) or 0,
            done and tonumber(done.n) or 0,
            earned and tonumber(earned.total) or 0))
    if jobOf(src) == 'ordnungsamt' then
        local balance = MySQL.single.await(
            "SELECT balance FROM rp_ordnung_balance WHERE faction_key = 'ordnungsamt'")
        notify(src, ('Ordnungsamt-Konto: %d Euro Spielgeld. Queue: /ordnungqueue')
            :format(balance and tonumber(balance.balance) or 0))
    end
end, false)
