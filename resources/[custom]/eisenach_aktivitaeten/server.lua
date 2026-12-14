-- Eisenach RP: Aktivitaeten, Crime und NPC-Zeugen (100% Selfmade).
-- Alles Spielrelevante kommt aus SQL: rp_activities, rp_locations,
-- rp_items, rp_settings, rp_blackmarket_items, rp_fence_prices.
-- Serverseitig geprueft: Ort, Team, Mindest-Polizei, Cooldowns, Items,
-- einmalige Belohnung pro Teilnehmer, Logs, keine Duplikation.

local Activities = {}
local Locations = {}
local Settings = {}
local Cities = {}
local ready = false
local clientEventAt = {}

local function notify(src, msg, typ)
    if src and src > 0 then
        TriggerClientEvent('ox_lib:notify', src, { title = 'Eisenach RP', description = msg, type = typ or 'inform', duration = 8000 })
    end
end

local function cid(src)
    local ok, player = pcall(function() return exports.qbx_core:GetPlayer(src) end)
    if ok and player and player.PlayerData then return player.PlayerData.citizenid end
    return nil
end

local function srcByCid(citizenid)
    for _, src in ipairs(GetPlayers()) do
        local n = tonumber(src)
        if n and cid(n) == citizenid then return n end
    end
    return nil
end

local function coords(src)
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then return nil end
    return GetEntityCoords(ped)
end

local function dist(a, b)
    if not a or not b then return 999999.0 end
    local dx, dy, dz = a.x - b.x, a.y - b.y, a.z - b.z
    return math.sqrt(dx * dx + dy * dy + dz * dz)
end

local function nearLoc(src, loc, radius)
    local c = coords(src)
    return c and loc and dist(c, loc) <= (radius or 35)
end

local function setting(key, fallback)
    local v = Settings[key]
    if v == nil then return fallback end
    return tonumber(v) or fallback
end

local function settingBool(key, fallback)
    local v = Settings[key]
    if v == nil then return fallback end
    return v == '1' or v == 'true' or v == true
end

local function cleanText(value, maxLen)
    local s = tostring(value or '')
    s = s:gsub('[%c<>]', ' '):gsub('%s+', ' ')
    if #s > (maxLen or 255) then s = s:sub(1, maxLen or 255) end
    return s
end

local function money(amount)
    return ('%.2f Euro'):format(tonumber(amount) or 0)
end

local function log(category, citizenid, message)
    MySQL.insert.await('INSERT INTO rp_logs (category, citizenid, message) VALUES (?, ?, ?)',
        { category, citizenid or '', cleanText(message, 500) })
end

local function activityLog(sessionId, activityKey, citizenid, action, amount, itemKey, itemAmount, note)
    MySQL.insert.await([[INSERT INTO rp_activity_log
        (session_id, activity_key, citizenid, action, amount, item_key, item_amount, note)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?)]],
        { sessionId or 0, activityKey or '', citizenid or '', action, amount or 0, itemKey or '', itemAmount or 0, cleanText(note, 500) })
end

local function itemCount(src, item)
    if not item or item == '' then return 0 end
    local ok, count = pcall(function() return exports.ox_inventory:Search(src, 'count', item) end)
    return ok and tonumber(count) or 0
end

local function addItem(src, item, amount)
    if not item or item == '' or (amount or 0) <= 0 then return true end
    local ok, result = pcall(function() return exports.ox_inventory:AddItem(src, item, amount) end)
    return ok and result ~= false
end

local function removeItem(src, item, amount)
    if not item or item == '' or (amount or 0) <= 0 then return true end
    if itemCount(src, item) < amount then return false end
    local ok, result = pcall(function() return exports.ox_inventory:RemoveItem(src, item, amount) end)
    return ok and result ~= false
end

local function addMoney(citizenid, kind, amount, reason)
    if (amount or 0) <= 0 then return true end
    local ok, result = pcall(function() return exports.eisenach_core:AddMoney(citizenid, kind, amount, reason) end)
    return ok and result ~= false
end

local function removeMoney(citizenid, kind, amount, reason)
    if (amount or 0) <= 0 then return true end
    local ok, result = pcall(function() return exports.eisenach_core:RemoveMoney(citizenid, kind, amount, reason) end)
    return ok and result == true
end

local function payFee(citizenid, amount, reason)
    if (amount or 0) <= 0 then return true end
    if removeMoney(citizenid, 'cash', amount, reason) then return true end
    return removeMoney(citizenid, 'balance', amount, reason)
end

local function jobInfo(citizenid)
    return MySQL.single.await([[SELECT c.job, c.job_grade, COALESCE(p.on_duty,0) AS on_duty
        FROM rp_characters c LEFT JOIN rp_player_jobs p ON p.citizenid = c.citizenid AND p.job = c.job
        WHERE c.citizenid = ?]], { citizenid })
end

local function isPoliceOnDuty(citizenid)
    local row = citizenid and jobInfo(citizenid)
    return row and row.job == 'police' and tonumber(row.on_duty) == 1
end

local function policeOnline()
    local count = 0
    for _, src in ipairs(GetPlayers()) do
        local citizenid = cid(tonumber(src))
        if citizenid and isPoliceOnDuty(citizenid) then count = count + 1 end
    end
    return count
end

local function nearestCity(x, y)
    local best, bestDist = nil, 999999999
    for _, city in pairs(Cities) do
        local dx, dy = x - (city.center_x or city.x or 0), y - (city.center_y or city.y or 0)
        local d = dx * dx + dy * dy
        if d < bestDist then best, bestDist = city, d end
    end
    return best or { city_key = 'eisenach', name = 'Eisenach' }
end

local function stationFor(cityKey, agency)
    local row = MySQL.single.await([[SELECT label FROM rp_city_services
        WHERE city_key = ? AND agency = ? LIMIT 1]], { cityKey, agency })
    if row and row.label and row.label ~= '' then return row.label end
    if agency == 'rettung' then return cityKey == 'gotha' and 'Helios Klinikum Gotha' or 'St. Georg Klinikum Eisenach' end
    return cityKey == 'gotha' and 'Polizeiinspektion Gotha' or 'Polizei Eisenach'
end

local function notifyAgency(agency, msg, x, y, z)
    for _, src in ipairs(GetPlayers()) do
        local n = tonumber(src)
        local citizenid = n and cid(n)
        if citizenid then
            local row = jobInfo(citizenid)
            local wantedJob = agency == 'rettung' and 'ambulance' or 'police'
            local dispatcher = MySQL.single.await('SELECT citizenid FROM rp_dispatchers WHERE citizenid = ? AND agency = ?', { citizenid, agency })
            if (row and row.job == wantedJob and tonumber(row.on_duty) == 1) or dispatcher then
                notify(n, msg, 'error')
                if x then TriggerClientEvent('eisenach_aktivitaeten:alarmBlip', n, x, y, z, msg) end
            end
        end
    end
end

local function createDispatch(agency, callerCid, description, priority, x, y, z, cityKey, source, witnessId)
    local city = Cities[cityKey] or nearestCity(x, y)
    local station = stationFor(city.city_key, agency)
    local id = MySQL.insert.await([[INSERT INTO rp_dispatch_calls
        (agency, caller_citizenid, description, priority, x, y, z, status, city_key, city_name, station_label, source, witness_report_id)
        VALUES (?, ?, ?, ?, ?, ?, ?, 'offen', ?, ?, ?, ?, ?)]],
        { agency, callerCid or '', cleanText(description, 500), priority or 2, x, y, z,
          city.city_key, city.name, station, source or 'spieler', witnessId or 0 })
    local label = source == 'npc_zeuge' and 'NPC-Zeuge' or (source == 'fehlalarm' and 'Fehlalarm?' or 'Alarm')
    notifyAgency(agency, ('%s (%s, %s): %s'):format(label, city.name, station, description), x, y, z)
    TriggerEvent('eisenach_extras:dispatchAlarm', { callId = id, agency = agency, description = description,
        priority = priority or 2, x = x, y = y, z = z, cityKey = city.city_key, source = source or 'spieler' })
    return id, city, station
end

local function isNight()
    local hour = tonumber(os.date('%H')) or 12
    local startHour = setting('witness_night_start_hour', 22)
    local endHour = setting('witness_night_end_hour', 6)
    if startHour > endHour then return hour >= startHour or hour < endHour end
    return hour >= startHour and hour < endHour
end

local witnessNames = { 'Anwohner', 'Passantin', 'Passant', 'Zeugin', 'Zeuge', 'Nachbar', 'Kundin', 'Kunde', 'Autofahrer', 'Spaziergängerin' }

-- NPC-Zeugen: verzögert, Chance/Nacht/Maske/Cooldown aus SQL.
local function scheduleWitness(opts)
    if not settingBool('witness_enabled', true) then return end
    local baseChance = opts.chance
    if baseChance == nil then
        if opts.eventType == 'schuesse' then baseChance = setting('witness_chance_shots', 85)
        elseif opts.eventType == 'schlaegerei' then baseChance = setting('witness_chance_fight', 55)
        elseif opts.agency == 'rettung' or opts.eventType == 'unfall' or opts.eventType == 'verletzte' then baseChance = setting('witness_chance_accident', 75)
        else baseChance = setting('witness_chance_crime', 65) end
    end
    local chance = baseChance
    if isNight() then chance = chance * setting('witness_night_factor_percent', 45) / 100 end
    local roll = math.random(1, 100)
    local falseAlarm = roll > chance and roll <= chance + setting('witness_false_alarm_chance', 3)
    if roll > chance and not falseAlarm then
        log('zeugen', opts.citizenid or '', ('Kein NPC-Zeuge: %s Chance %.0f%% Wurf %d'):format(opts.eventType, chance, roll))
        return
    end

    local gridX = math.floor((opts.x or 0) / 100)
    local gridY = math.floor((opts.y or 0) / 100)
    local cooldownKey = ('%s:%s:%d:%d'):format(opts.agency or 'police', opts.eventType, gridX, gridY)
    local existing = MySQL.single.await('SELECT available_at FROM rp_witness_cooldowns WHERE cooldown_key = ? AND available_at > NOW()', { cooldownKey })
    if existing then return end
    MySQL.query.await([[INSERT INTO rp_witness_cooldowns (cooldown_key, available_at)
        VALUES (?, DATE_ADD(NOW(), INTERVAL ? SECOND))
        ON DUPLICATE KEY UPDATE available_at = VALUES(available_at)]],
        { cooldownKey, setting('witness_cooldown_sec', 180) })

    local minDelay = setting('witness_delay_min_sec', 8)
    local maxDelay = math.max(minDelay, setting('witness_delay_max_sec', 35))
    local delay = math.random(math.floor(minDelay), math.floor(maxDelay)) * 1000
    local city = Cities[opts.cityKey or ''] or nearestCity(opts.x or 0, opts.y or 0)
    local masked = opts.masked == true
    local description = cleanText(opts.description or opts.eventType, 500)
    local suspect = cleanText(opts.suspectDescription or '', 500)
    if masked then
        suspect = 'Maskierte Person(en), Gesicht nicht erkennbar. ' .. suspect:sub(1, 140)
        if math.random(1, 100) > setting('witness_mask_description_percent', 35) then
            suspect = 'Maskierte Person(en), keine genaue Beschreibung möglich.'
        end
    elseif suspect == '' then
        suspect = 'Personenbeschreibung nur grob möglich.'
    end
    if falseAlarm then
        description = 'Möglicher Vorfall gemeldet, Lage unklar: ' .. description
        suspect = 'Keine sichere Täterbeschreibung.'
    end
    local caller = witnessNames[math.random(#witnessNames)] .. ' (NPC-Zeuge)'
    local agency = opts.agency or 'police'
    local priority = falseAlarm and 3 or (opts.priority or 1)
    local suspectCount = falseAlarm and 0 or math.max(1, tonumber(opts.suspectCount) or 1)
    local weapon = (not falseAlarm and opts.weapon) and 1 or 0
    local plate = falseAlarm and '' or cleanText(opts.vehiclePlate or '', 16)
    local model = falseAlarm and '' or cleanText(opts.vehicleModel or '', 64)

    CreateThread(function()
        Wait(delay)
        local station = stationFor(city.city_key, agency)
        local full = ('%s | Ort: %s (%s) | Täter: %d | Waffen: %s | Beschreibung: %s'):format(
            description, city.name, station, suspectCount, weapon == 1 and 'ja' or 'nein/unbekannt', suspect)
        if model ~= '' or plate ~= '' then
            full = full .. (' | Fahrzeug: %s %s'):format(model, plate)
        end
        local witnessId = MySQL.insert.await([[INSERT INTO rp_witness_reports
            (source, agency, event_type, session_id, activity_key, caller_name, description,
             suspect_description, suspect_count, weapon, vehicle_model, vehicle_plate,
             city_key, city_name, station_label, x, y, z, status)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'gemeldet')]],
            { falseAlarm and 'fehlalarm' or 'npc_zeuge', agency, opts.eventType, opts.sessionId or 0,
              opts.activityKey or '', caller, full, suspect, suspectCount, weapon, model, plate,
              city.city_key, city.name, station, opts.x or 0, opts.y or 0, opts.z or 0 })
        local dispatchId = createDispatch(agency, '', full, priority, opts.x or 0, opts.y or 0, opts.z or 0,
            city.city_key, falseAlarm and 'fehlalarm' or 'npc_zeuge', witnessId)
        MySQL.update.await('UPDATE rp_witness_reports SET dispatch_call_id = ? WHERE id = ?', { dispatchId, witnessId })
        log('zeugen', opts.citizenid or '', ('NPC-Zeuge %s %s Dispatch #%s'):format(agency, opts.eventType, tostring(dispatchId)))
    end)
end

local function setWanted(citizenid, level, reason)
    if not citizenid or (level or 0) <= 0 then return end
    local minutes = setting('wanted_decay_minutes', 45) * level
    MySQL.query.await([[INSERT INTO rp_wanted_levels (citizenid, level, reason, expires_at)
        VALUES (?, ?, ?, DATE_ADD(NOW(), INTERVAL ? MINUTE))
        ON DUPLICATE KEY UPDATE level = GREATEST(level, VALUES(level)),
        reason = VALUES(reason), expires_at = GREATEST(expires_at, VALUES(expires_at))]],
        { citizenid, math.min(5, level), cleanText(reason, 400), minutes })
    MySQL.query.await([[INSERT INTO rp_warrants (citizenid, reason, issued_by, active)
        SELECT ?, ?, 'system', 1 WHERE NOT EXISTS
        (SELECT 1 FROM rp_warrants WHERE citizenid = ? AND active = 1 AND reason = ?)]],
        { citizenid, cleanText(reason, 400), citizenid, cleanText(reason, 400) })
end

local function createTraces(session, activity, participants)
    if math.random(1, 100) > setting('crime_trace_chance', 70) then return end
    local types = { 'fingerabdruck', 'kamera', 'fussabdruck', 'fahrzeugspur', 'werkzeugspur', 'dna' }
    local count = math.random(1, 3)
    for i = 1, count do
        local participant = participants[math.random(#participants)]
        local traceType = types[math.random(#types)]
        if session.masked == 1 and traceType == 'kamera' then traceType = 'fussabdruck' end
        MySQL.insert.await([[INSERT INTO rp_crime_traces
            (session_id, activity_key, citizenid, trace_type, description, x, y, z, expires_at)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, DATE_ADD(NOW(), INTERVAL ? MINUTE))]],
            { session.id, activity.activity_key, participant.citizenid or '', traceType,
              ('Spur von %s: %s'):format(activity.label, traceType),
              session.x + math.random(-8, 8), session.y + math.random(-8, 8), session.z,
              setting('crime_trace_expire_minutes', 90) })
    end
end

local function loadCatalog()
    Activities, Locations, Settings, Cities = {}, {}, {}, {}
    for _, row in ipairs(MySQL.query.await('SELECT * FROM rp_activities WHERE active = 1 ORDER BY sort_order, label') or {}) do
        Activities[row.activity_key] = row
    end
    for _, row in ipairs(MySQL.query.await('SELECT * FROM rp_locations WHERE active = 1') or {}) do
        Locations[row.loc_key] = row
    end
    for _, row in ipairs(MySQL.query.await('SELECT setting_key, `value` FROM rp_settings') or {}) do
        Settings[row.setting_key] = row.value
    end
    for _, row in ipairs(MySQL.query.await('SELECT * FROM rp_cities WHERE active = 1') or {}) do
        Cities[row.city_key] = row
    end
    ready = true
    print(('[eisenach_aktivitaeten] %d Aktivitaeten aus SQL geladen.'):format(#MySQL.query.await('SELECT activity_key FROM rp_activities WHERE active = 1') or {}))
    for _, src in ipairs(GetPlayers()) do
        TriggerClientEvent('eisenach_aktivitaeten:sync', tonumber(src), Activities, Locations)
    end
end

CreateThread(function()
    while GetResourceState('oxmysql') ~= 'started' do Wait(500) end
    Wait(1000)
    -- Abgebrochene Sessions aus einem Neustart sauber schließen.
    MySQL.update.await([[UPDATE rp_activity_sessions SET status = 'abgebrochen', finished_at = NOW()
        WHERE status IN ('sammeln','aktiv') AND created_at < DATE_SUB(NOW(), INTERVAL 2 HOUR)]])
    loadCatalog()
end)

AddEventHandler('eisenach_db:reloaded', function()
    CreateThread(function() Wait(250) loadCatalog() end)
end)

RegisterNetEvent('eisenach_aktivitaeten:requestSync', function()
    local src = source
    if ready then TriggerClientEvent('eisenach_aktivitaeten:sync', src, Activities, Locations) end
end)

local function activeSessionFor(citizenid)
    return MySQL.single.await([[SELECT s.* FROM rp_activity_sessions s
        JOIN rp_activity_participants p ON p.session_id = s.id
        WHERE p.citizenid = ? AND s.status IN ('sammeln','aktiv')
        ORDER BY s.id DESC LIMIT 1]], { citizenid })
end

local function participants(sessionId)
    return MySQL.query.await('SELECT * FROM rp_activity_participants WHERE session_id = ? ORDER BY joined_at', { sessionId }) or {}
end

local function cooldownLeft(scopeType, scopeKey, activityKey)
    local row = MySQL.single.await([[SELECT TIMESTAMPDIFF(SECOND, NOW(), available_at) AS left_sec
        FROM rp_activity_cooldowns WHERE scope_type = ? AND scope_key = ? AND activity_key = ?
        AND available_at > NOW()]], { scopeType, scopeKey, activityKey })
    return row and tonumber(row.left_sec) or 0
end

local function setCooldown(scopeType, scopeKey, activityKey, seconds)
    if (seconds or 0) <= 0 then return end
    MySQL.query.await([[INSERT INTO rp_activity_cooldowns (scope_type, scope_key, activity_key, available_at)
        VALUES (?, ?, ?, DATE_ADD(NOW(), INTERVAL ? SECOND))
        ON DUPLICATE KEY UPDATE available_at = VALUES(available_at)]],
        { scopeType, scopeKey, activityKey, seconds })
end

local function appearanceText(data)
    if type(data) ~= 'table' then return '', '', '', false, false end
    local parts = {}
    if data.top then parts[#parts + 1] = 'Oberteil #' .. cleanText(data.top, 12) end
    if data.pants then parts[#parts + 1] = 'Hose #' .. cleanText(data.pants, 12) end
    if data.shoes then parts[#parts + 1] = 'Schuhe #' .. cleanText(data.shoes, 12) end
    if data.hat then parts[#parts + 1] = 'Kopfbedeckung #' .. cleanText(data.hat, 12) end
    if data.hair then parts[#parts + 1] = 'Haare #' .. cleanText(data.hair, 12) end
    return table.concat(parts, ', '), cleanText(data.plate or '', 16),
        cleanText(data.vehicleModel or '', 64), data.masked == true, data.weapon == true
end

local function startActivity(src, activityKey, appearance)
    local citizenid = cid(src)
    local activity = Activities[activityKey]
    if not citizenid or not activity then notify(src, 'Aktivität nicht gefunden.', 'error') return end
    local loc = Locations[activity.loc_key]
    if not loc or not nearLoc(src, loc, math.max(15, tonumber(activity.radius_m) or 35)) then
        notify(src, ('Du musst bei %s sein. Wegpunkt: /aktivitaeten'):format(loc and loc.name or activity.label), 'error')
        if loc then TriggerClientEvent('eisenach_aktivitaeten:waypoint', src, loc.x, loc.y) end
        return
    end
    if activeSessionFor(citizenid) then notify(src, 'Du bist schon in einer Aktivität. /aktivitaet status', 'error') return end
    local police = policeOnline()
    if police < (tonumber(activity.min_police) or 0) then
        notify(src, ('Nicht genug Polizei im Dienst: %d/%d. Große Raube brauchen Mindest-Polizei.'):format(police, activity.min_police), 'error')
        return
    end
    local leftGlobal = cooldownLeft('global', activity.loc_key, activityKey)
    local leftPlayer = cooldownLeft('player', citizenid, activityKey)
    if leftGlobal > 0 or leftPlayer > 0 then
        notify(src, ('Cooldown: noch %d Sekunden.'):format(math.max(leftGlobal, leftPlayer)), 'error')
        return
    end
    if activity.required_item ~= '' and itemCount(src, activity.required_item) < (tonumber(activity.required_amount) or 1) then
        notify(src, ('Dir fehlt: %s x%d'):format(activity.required_item, activity.required_amount), 'error')
        return
    end
    if activityKey == 'hauseinbruch' then
        local c = coords(src)
        local house = MySQL.single.await([[SELECT id, address, owner_citizenid, alarm FROM rp_houses
            WHERE ABS(x - ?) < 45 AND ABS(y - ?) < 45 ORDER BY POW(x - ?,2) + POW(y - ?,2) LIMIT 1]],
            { c.x, c.y, c.x, c.y })
        if not house then notify(src, 'Kein Wohnhaus in der Nähe.', 'error') return end
        if house.owner_citizenid == citizenid then notify(src, 'Dein eigenes Haus kannst du nicht einbrechen.', 'error') return end
    end
    if activityKey == 'gefaengnisausbruch' then
        local jail = MySQL.single.await('SELECT id FROM rp_jail WHERE citizenid = ? AND released_at IS NULL ORDER BY id DESC LIMIT 1', { citizenid })
        if not jail then notify(src, 'Gefängnisausbruch geht nur, wenn du in Haft bist.', 'error') return end
    end
    if not payFee(citizenid, tonumber(activity.entry_fee) or 0, activity.label) then
        notify(src, ('Nicht genug Geld für Eintritt/Gebühr: %s'):format(money(activity.entry_fee)), 'error')
        return
    end
    if tonumber(activity.consume_required) == 1 and activity.required_item ~= '' then
        if not removeItem(src, activity.required_item, tonumber(activity.required_amount) or 1) then
            notify(src, 'Benötigtes Item konnte nicht verbraucht werden.', 'error')
            return
        end
    end

    local desc, plate, model, masked, weapon = appearanceText(appearance)
    if itemCount(src, 'maske') > 0 then masked = true end
    local sessionId = MySQL.insert.await([[INSERT INTO rp_activity_sessions
        (activity_key, leader_citizenid, status, city_key, x, y, z, suspect_description,
         vehicle_plate, vehicle_model, weapon, masked)
        VALUES (?, ?, 'sammeln', ?, ?, ?, ?, ?, ?, ?, ?, ?)]],
        { activityKey, citizenid, activity.city_key, loc.x, loc.y, loc.z, desc, plate, model,
          weapon and 1 or 0, masked and 1 or 0 })
    MySQL.insert.await('INSERT INTO rp_activity_participants (session_id, citizenid, role) VALUES (?, ?, ?)',
        { sessionId, citizenid, 'leiter' })
    setCooldown('global', activity.loc_key, activityKey, tonumber(activity.global_cooldown_sec) or 0)
    setCooldown('player', citizenid, activityKey, tonumber(activity.player_cooldown_sec) or 0)
    activityLog(sessionId, activityKey, citizenid, 'erstellt', 0, '', 0, activity.label)
    log(activity.category == 'crime' and 'crime' or 'aktivitaeten', citizenid,
        ('%s Session #%d erstellt'):format(activity.label, sessionId))

    if (tonumber(activity.min_team) or 1) <= 1 then
        launchSession(src, sessionId)
    else
        notify(src, ('%s: Team sammeln (%d-%d). Andere: /aktivitaet beitreten %d, dann Leiter: /aktivitaet los'):format(
            activity.label, activity.min_team, activity.max_team, sessionId), 'success')
    end
end

function launchSession(src, sessionId)
    local citizenid = cid(src)
    local session = MySQL.single.await('SELECT * FROM rp_activity_sessions WHERE id = ?', { sessionId })
    if not session or session.status ~= 'sammeln' then notify(src, 'Session nicht startbar.', 'error') return end
    if session.leader_citizenid ~= citizenid then notify(src, 'Nur der Leiter startet mit /aktivitaet los.', 'error') return end
    local activity = Activities[session.activity_key]
    local team = participants(sessionId)
    if #team < (tonumber(activity.min_team) or 1) then
        notify(src, ('Team zu klein: %d/%d'):format(#team, activity.min_team), 'error') return
    end
    if #team > (tonumber(activity.max_team) or 4) then notify(src, 'Team zu groß.', 'error') return end
    local police = policeOnline()
    if police < (tonumber(activity.min_police) or 0) then
        notify(src, ('Nicht genug Polizei im Dienst: %d/%d'):format(police, activity.min_police), 'error') return
    end
    local loc = Locations[activity.loc_key]
    for _, p in ipairs(team) do
        local pSrc = srcByCid(p.citizenid)
        if not pSrc or not nearLoc(pSrc, loc, math.max(20, tonumber(activity.radius_m) or 35)) then
            notify(src, 'Alle Teilnehmer müssen am Startort sein.', 'error') return
        end
    end
    local updated = MySQL.update.await([[UPDATE rp_activity_sessions
        SET status = 'aktiv', started_at = NOW(), ends_at = DATE_ADD(NOW(), INTERVAL ? SECOND)
        WHERE id = ? AND status = 'sammeln']], { tonumber(activity.duration_sec) or 60, sessionId })
    if not updated or updated == 0 then notify(src, 'Session wurde schon gestartet.', 'error') return end
    session.status = 'aktiv'
    activityLog(sessionId, activity.activity_key, citizenid, 'gestartet', 0, '', #team, activity.label)

    for _, p in ipairs(team) do
        local pSrc = srcByCid(p.citizenid)
        if pSrc then
            notify(pSrc, ('%s läuft: %d Sekunden. %s'):format(activity.label, activity.duration_sec, activity.description), 'inform')
            if activity.finish_loc_key ~= '' and Locations[activity.finish_loc_key] then
                local finish = Locations[activity.finish_loc_key]
                TriggerClientEvent('eisenach_aktivitaeten:waypoint', pSrc, finish.x, finish.y)
                notify(pSrc, ('Ziel: %s (Wegpunkt gesetzt).'):format(finish.name), 'inform')
            end
            if activity.minigame ~= '' then
                TriggerClientEvent('eisenach_aktivitaeten:minigame', pSrc, sessionId, activity.minigame, activity.label)
            end
        end
    end

    if activity.category == 'crime' then
        for _, p in ipairs(team) do setWanted(p.citizenid, tonumber(activity.wanted_level) or 0, activity.label) end
        createTraces(session, activity, team)
        if tonumber(activity.alarm) == 1 then
            local dispatchId = createDispatch('police', '', ('ALARM: %s in %s. Täter: %d, Waffen: %s.'):format(
                activity.label, loc.name, #team, session.weapon == 1 and 'ja' or 'unbekannt'),
                1, session.x, session.y, session.z, activity.city_key, 'alarm', nil)
            MySQL.update.await('UPDATE rp_activity_sessions SET alarm_sent = 1, dispatch_call_id = ? WHERE id = ?', { dispatchId, sessionId })
        end
        scheduleWitness({
            agency = 'police', eventType = activity.activity_key, activityKey = activity.activity_key,
            sessionId = sessionId, citizenid = citizenid, chance = tonumber(activity.witness_chance) or nil,
            description = activity.label .. ' bei ' .. loc.name,
            suspectDescription = session.suspect_description, suspectCount = #team,
            weapon = session.weapon == 1, masked = session.masked == 1,
            vehiclePlate = session.vehicle_plate, vehicleModel = session.vehicle_model,
            cityKey = activity.city_key, x = session.x, y = session.y, z = session.z, priority = 1,
        })
    end
end

local function finishSession(session)
    local activity = Activities[session.activity_key]
    if not activity then return end
    local claimed = MySQL.update.await([[UPDATE rp_activity_sessions SET status = 'abgeschlossen', finished_at = NOW()
        WHERE id = ? AND status = 'aktiv']], { session.id })
    if not claimed or claimed == 0 then return end
    local team = participants(session.id)
    local finishLoc = activity.finish_loc_key ~= '' and Locations[activity.finish_loc_key] or Locations[activity.loc_key]
    local present = {}
    for _, p in ipairs(team) do
        local pSrc = srcByCid(p.citizenid)
        if pSrc and nearLoc(pSrc, finishLoc, math.max(25, tonumber(activity.radius_m) or 35)) then
            present[#present + 1] = { cid = p.citizenid, src = pSrc }
        end
    end
    local success = #present > 0 and math.random(1, 100) <= (tonumber(activity.success_chance) or 100)
    if activity.minigame ~= '' and tonumber(session.minigame_done) ~= 1 and activity.category == 'crime' then
        success = false
    end
    if not success then
        MySQL.update.await("UPDATE rp_activity_sessions SET status = 'fehlgeschlagen' WHERE id = ?", { session.id })
        for _, p in ipairs(team) do
            MySQL.query.await([[INSERT INTO rp_activity_stats (citizenid, activity_key, failures, last_at)
                VALUES (?, ?, 1, NOW()) ON DUPLICATE KEY UPDATE failures = failures + 1, last_at = NOW()]],
                { p.citizenid, activity.activity_key })
            local pSrc = srcByCid(p.citizenid)
            if pSrc then notify(pSrc, ('%s fehlgeschlagen: Ziel/Minigame/Zeit nicht geschafft.'):format(activity.label), 'error') end
        end
        activityLog(session.id, activity.activity_key, session.leader_citizenid, 'fehlgeschlagen', 0, '', #present, activity.label)
        return
    end

    local totalCash = 0
    if tonumber(activity.reward_max) > 0 then
        totalCash = math.random(math.floor(tonumber(activity.reward_min) or 0), math.floor(tonumber(activity.reward_max) or 0))
    end
    -- Geldwäsche: markierte Bündel wurden verbraucht, Auszahlung nach Gebühr.
    if activity.activity_key == 'geldwaesche' then
        local bundles = tonumber(activity.required_amount) or 5
        local gross = bundles * setting('marked_money_value', 100)
        totalCash = math.floor(gross * (100 - setting('money_laundry_fee_percent', 25)) / 100)
    end
    local share = #present > 0 and math.floor(totalCash / #present) or 0
    MySQL.update.await('UPDATE rp_activity_sessions SET loot_amount = ? WHERE id = ?', { totalCash, session.id })

    for _, p in ipairs(present) do
        local claimedReward = MySQL.update.await([[UPDATE rp_activity_participants SET reward_claimed = 1
            WHERE session_id = ? AND citizenid = ? AND reward_claimed = 0]], { session.id, p.cid })
        if claimedReward and claimedReward > 0 then
            local itemAmount = 0
            if activity.reward_item ~= '' and tonumber(activity.item_max) > 0 then
                itemAmount = math.random(tonumber(activity.item_min) or 0, tonumber(activity.item_max) or 0)
                -- Bankbeute ist Gesamtbeute: Bündel auf Team verteilen.
                if activity.activity_key:find('bankraub') or activity.activity_key == 'geldtransporter' then
                    itemAmount = math.max(1, math.floor(itemAmount / #present))
                end
                if itemAmount > 0 and not addItem(p.src, activity.reward_item, itemAmount) then
                    notify(p.src, 'Inventar voll: Item-Beute konnte nicht gegeben werden.', 'error')
                    itemAmount = 0
                end
            end
            if share > 0 then addMoney(p.cid, activity.category == 'crime' and 'cash' or 'balance', share, activity.label) end
            if activity.skill ~= '' and tonumber(activity.xp) > 0 then
                pcall(function() exports.eisenach_player:AddSkillXp(p.cid, activity.skill, tonumber(activity.xp)) end)
            end
            MySQL.query.await([[INSERT INTO rp_activity_stats (citizenid, activity_key, completions, earned, last_at)
                VALUES (?, ?, 1, ?, NOW()) ON DUPLICATE KEY UPDATE completions = completions + 1,
                earned = earned + VALUES(earned), last_at = NOW()]], { p.cid, activity.activity_key, share })
            activityLog(session.id, activity.activity_key, p.cid, 'belohnung', share, activity.reward_item, itemAmount, activity.label)
            notify(p.src, ('%s geschafft: %s%s'):format(activity.label, money(share),
                itemAmount > 0 and (' + ' .. itemAmount .. 'x ' .. activity.reward_item) or ''), 'success')
        end
    end

    if activity.activity_key == 'gefaengnisausbruch' then
        for _, p in ipairs(present) do
            MySQL.update.await('UPDATE rp_jail SET released_at = NOW() WHERE citizenid = ? AND released_at IS NULL', { p.cid })
            notify(p.src, 'Ausbruch geschafft. Fahndung läuft weiter!', 'error')
        end
    end
    if activity.category == 'crime' then
        createTraces(session, activity, team)
        log('crime', session.leader_citizenid, ('%s abgeschlossen, Beute %s'):format(activity.label, money(totalCash)))
    end
end

CreateThread(function()
    while true do
        Wait(math.max(1, setting('activity_tick_sec', 5)) * 1000)
        if ready then
            local due = MySQL.query.await([[SELECT * FROM rp_activity_sessions
                WHERE status = 'aktiv' AND ends_at <= NOW() ORDER BY ends_at LIMIT 20]]) or {}
            for _, session in ipairs(due) do finishSession(session) end
            MySQL.update.await([[UPDATE rp_activity_sessions SET status = 'abgebrochen', finished_at = NOW()
                WHERE status = 'sammeln' AND created_at < DATE_SUB(NOW(), INTERVAL 10 MINUTE)]])
            MySQL.update.await('UPDATE rp_wanted_levels SET level = GREATEST(level - 1, 0) WHERE expires_at <= NOW() AND level > 0')
        end
    end
end)

RegisterNetEvent('eisenach_aktivitaeten:start', function(activityKey, appearance)
    startActivity(source, cleanText(activityKey, 64), appearance)
end)

RegisterNetEvent('eisenach_aktivitaeten:minigameResult', function(sessionId, success)
    local src = source
    local citizenid = cid(src)
    sessionId = tonumber(sessionId)
    if not citizenid or not sessionId then return end
    local row = MySQL.single.await([[SELECT s.*, a.minigame, a.label FROM rp_activity_sessions s
        JOIN rp_activities a ON a.activity_key = s.activity_key
        JOIN rp_activity_participants p ON p.session_id = s.id AND p.citizenid = ?
        WHERE s.id = ? AND s.status = 'aktiv']], { citizenid, sessionId })
    if not row or row.minigame == '' then return end
    if success == true then
        MySQL.update.await('UPDATE rp_activity_sessions SET minigame_done = 1 WHERE id = ?', { sessionId })
        notify(src, 'Minigame geschafft: Tresor/Vitrine/Schloss offen.', 'success')
        activityLog(sessionId, row.activity_key, citizenid, 'minigame_ok', 0, '', 0, row.label)
    else
        notify(src, 'Minigame fehlgeschlagen. Alarm/Zeugen werden wahrscheinlicher.', 'error')
        activityLog(sessionId, row.activity_key, citizenid, 'minigame_fail', 0, '', 0, row.label)
        scheduleWitness({
            agency = 'police', eventType = row.activity_key, activityKey = row.activity_key,
            sessionId = sessionId, citizenid = citizenid, chance = 90,
            description = row.label .. ' (fehlgeschlagener Hack/Alarm)',
            suspectDescription = row.suspect_description, suspectCount = #participants(sessionId),
            weapon = row.weapon == 1, masked = row.masked == 1,
            vehiclePlate = row.vehicle_plate, vehicleModel = row.vehicle_model,
            cityKey = row.city_key, x = row.x, y = row.y, z = row.z, priority = 1,
        })
    end
end)

RegisterCommand('aktivitaeten', function(src, args)
    local filter = (args[1] or 'alle'):lower()
    local rows = {}
    for _, a in pairs(Activities) do
        if filter == 'alle' or a.category == filter or (filter == 'boese' and a.category == 'crime') then
            local loc = Locations[a.loc_key]
            rows[#rows + 1] = {
                key = a.activity_key, label = a.label, category = a.category,
                description = a.description, locName = loc and loc.name or a.loc_key,
                x = loc and loc.x, y = loc and loc.y, minPolice = a.min_police,
                minTeam = a.min_team, maxTeam = a.max_team, duration = a.duration_sec,
                requiredItem = a.required_item,
            }
        end
    end
    table.sort(rows, function(a, b) return a.label < b.label end)
    TriggerClientEvent('eisenach_aktivitaeten:menu', src, rows)
end, false)

RegisterCommand('aktivitaet', function(src, args)
    local citizenid = cid(src)
    local sub = (args[1] or ''):lower()
    if sub == 'beitreten' then
        local sessionId = tonumber(args[2])
        local session = sessionId and MySQL.single.await('SELECT * FROM rp_activity_sessions WHERE id = ?', { sessionId })
        if not session or session.status ~= 'sammeln' then notify(src, 'Session nicht offen.', 'error') return end
        local activity = Activities[session.activity_key]
        if #participants(sessionId) >= (tonumber(activity.max_team) or 4) then notify(src, 'Team voll.', 'error') return end
        if activeSessionFor(citizenid) then notify(src, 'Du bist schon in einer Aktivität.', 'error') return end
        local loc = Locations[activity.loc_key]
        if not nearLoc(src, loc, math.max(20, tonumber(activity.radius_m) or 35)) then notify(src, 'Du musst am Startort sein.', 'error') return end
        MySQL.query.await('INSERT IGNORE INTO rp_activity_participants (session_id, citizenid) VALUES (?, ?)', { sessionId, citizenid })
        notify(src, ('Beigetreten: %s (#%d). Leiter startet mit /aktivitaet los.'):format(activity.label, sessionId), 'success')
        local leaderSrc = srcByCid(session.leader_citizenid)
        if leaderSrc then notify(leaderSrc, ('Team jetzt %d/%d.'):format(#participants(sessionId), activity.max_team)) end
    elseif sub == 'los' then
        local session = activeSessionFor(citizenid)
        if session then launchSession(src, session.id) else notify(src, 'Keine offene Session.', 'error') end
    elseif sub == 'status' then
        local session = activeSessionFor(citizenid)
        if not session then notify(src, 'Keine aktive Aktivität.') return end
        local a = Activities[session.activity_key]
        notify(src, ('#%d %s: %s, Team %d, Geiseln %d, Minigame %s, Ende %s'):format(
            session.id, a and a.label or session.activity_key, session.status,
            #participants(session.id), session.hostage_count or 0,
            tonumber(session.minigame_done) == 1 and 'ok' or 'offen', tostring(session.ends_at or '-')))
    elseif sub == 'abbrechen' then
        local session = activeSessionFor(citizenid)
        if not session then notify(src, 'Keine aktive Aktivität.', 'error') return end
        if session.leader_citizenid == citizenid then
            MySQL.update.await("UPDATE rp_activity_sessions SET status = 'abgebrochen', finished_at = NOW() WHERE id = ?", { session.id })
            notify(src, 'Aktivität abgebrochen.', 'error')
        else
            MySQL.query.await('DELETE FROM rp_activity_participants WHERE session_id = ? AND citizenid = ?', { session.id, citizenid })
            notify(src, 'Du hast die Aktivität verlassen.', 'error')
        end
        activityLog(session.id, session.activity_key, citizenid, 'abgebrochen', 0, '', 0, '')
    elseif sub ~= '' and Activities[sub] then
        TriggerClientEvent('eisenach_aktivitaeten:startWithAppearance', src, sub)
    else
        notify(src, '/aktivitaeten [crime|neutral], /aktivitaet KEY, beitreten ID, los, status, abbrechen')
    end
end, false)

RegisterCommand('geisel', function(src, args)
    local citizenid = cid(src)
    local sub = (args[1] or ''):lower()
    local session = activeSessionFor(citizenid)
    if sub == 'nehmen' then
        local target = tonumber(args[2])
        local targetCid = target and cid(target)
        if not session or session.status ~= 'aktiv' or not targetCid then notify(src, 'Geisel nur während aktiver Raub-Session: /geisel nehmen ID', 'error') return end
        local a = Activities[session.activity_key]
        if not a or a.category ~= 'crime' then notify(src, 'Geiseln nur bei Crime.', 'error') return end
        if dist(coords(src), coords(target)) > 5 then notify(src, 'Ziel zu weit weg.', 'error') return end
        MySQL.query.await('INSERT IGNORE INTO rp_activity_hostages (session_id, citizenid, taken_by) VALUES (?, ?, ?)',
            { session.id, targetCid, citizenid })
        local count = MySQL.single.await('SELECT COUNT(*) AS c FROM rp_activity_hostages WHERE session_id = ? AND released_at IS NULL', { session.id })
        MySQL.update.await('UPDATE rp_activity_sessions SET hostage_count = ? WHERE id = ?', { count.c, session.id })
        notify(src, ('Geisel genommen. Geiseln: %d'):format(count.c), 'error')
        notify(target, 'Du bist Geisel. Bleib ruhig, Polizei kann verhandeln.', 'error')
        scheduleWitness({ agency = 'police', eventType = 'geiselnahme', activityKey = session.activity_key,
            sessionId = session.id, citizenid = citizenid, chance = 85,
            description = 'Geiselnahme bei ' .. a.label, suspectDescription = session.suspect_description,
            suspectCount = #participants(session.id), weapon = session.weapon == 1, masked = session.masked == 1,
            cityKey = session.city_key, x = session.x, y = session.y, z = session.z, priority = 1 })
    elseif sub == 'frei' then
        if not session then notify(src, 'Keine Session.', 'error') return end
        MySQL.update.await('UPDATE rp_activity_hostages SET released_at = NOW() WHERE session_id = ? AND released_at IS NULL', { session.id })
        MySQL.update.await('UPDATE rp_activity_sessions SET hostage_count = 0 WHERE id = ?', { session.id })
        notify(src, 'Geiseln freigelassen.', 'success')
    else
        notify(src, '/geisel nehmen ID | /geisel frei')
    end
end, false)

RegisterCommand('verhandeln', function(src, args)
    local citizenid = cid(src)
    local target = tonumber(args[1])
    local text = table.concat(args, ' ', 2)
    if not isPoliceOnDuty(citizenid) or not target or text == '' then
        notify(src, 'Polizei im Dienst: /verhandeln ID TEXT', 'error') return
    end
    notify(target, 'Polizei-Verhandlung: ' .. cleanText(text, 300), 'inform')
    notify(src, 'Verhandlungsnachricht gesendet.', 'success')
    log('crime', citizenid, 'Verhandlung mit Spieler ' .. target .. ': ' .. cleanText(text, 200))
end, false)

RegisterCommand('bestechen', function(src, args)
    local citizenid = cid(src)
    local target = tonumber(args[1])
    local amount = tonumber(args[2])
    local targetCid = target and cid(target)
    if not targetCid or not amount or amount <= 0 or amount > 50000 then notify(src, '/bestechen ID BETRAG', 'error') return end
    if dist(coords(src), coords(target)) > 6 then notify(src, 'Ziel zu weit weg.', 'error') return end
    local id = MySQL.insert.await([[INSERT INTO rp_bribe_offers (from_citizenid, to_citizenid, amount, expires_at)
        VALUES (?, ?, ?, DATE_ADD(NOW(), INTERVAL ? SECOND))]],
        { citizenid, targetCid, amount, setting('bribe_expire_sec', 120) })
    notify(src, ('Bestechung angeboten: %s. Warte auf Antwort.'):format(money(amount)), 'inform')
    notify(target, ('Bestechungsangebot #%d: %s. /bestechung annehmen oder ablehnen (riskant/illegal).'):format(id, money(amount)), 'error')
    local c = coords(src)
    scheduleWitness({ agency = 'police', eventType = 'bestechung', citizenid = citizenid,
        chance = setting('bribe_witness_chance', 35), description = 'Mögliche Bestechung beobachtet',
        suspectCount = 2, weapon = false, masked = itemCount(src, 'maske') > 0,
        x = c.x, y = c.y, z = c.z, priority = 2 })
end, false)

RegisterCommand('bestechung', function(src, args)
    local citizenid = cid(src)
    local decision = (args[1] or ''):lower()
    local offer = MySQL.single.await([[SELECT * FROM rp_bribe_offers WHERE to_citizenid = ?
        AND status = 'offen' AND expires_at > NOW() ORDER BY id DESC LIMIT 1]], { citizenid })
    if not offer then notify(src, 'Kein offenes Bestechungsangebot.', 'error') return end
    local fromSrc = srcByCid(offer.from_citizenid)
    if decision == 'annehmen' then
        if not removeMoney(offer.from_citizenid, 'cash', tonumber(offer.amount), 'Bestechung') then
            notify(src, 'Anbieter hat nicht genug Bargeld.', 'error') return
        end
        MySQL.update.await("UPDATE rp_bribe_offers SET status = 'angenommen', decided_at = NOW() WHERE id = ?", { offer.id })
        addMoney(citizenid, 'cash', tonumber(offer.amount), 'Bestechung angenommen')
        MySQL.update.await('UPDATE rp_wanted_levels SET level = GREATEST(level - 1, 0) WHERE citizenid = ?', { offer.from_citizenid })
        pcall(function() exports.eisenach_player:SchufaChange(citizenid, 'bestechung', -40, 'Bestechung angenommen') end)
        pcall(function() exports.eisenach_player:SchufaChange(offer.from_citizenid, 'bestechung', -40, 'Bestechung') end)
        notify(src, 'Bestechung angenommen. Schufa und Zeugen-Risiko inklusive.', 'error')
        if fromSrc then notify(fromSrc, 'Bestechung angenommen. Fahndung sinkt um 1.', 'success') end
    elseif decision == 'ablehnen' then
        MySQL.update.await("UPDATE rp_bribe_offers SET status = 'abgelehnt', decided_at = NOW() WHERE id = ?", { offer.id })
        setWanted(offer.from_citizenid, 3, 'Bestechungsversuch')
        notify(src, 'Bestechung abgelehnt und gemeldet.', 'success')
        if fromSrc then notify(fromSrc, 'Bestechung abgelehnt. Fahndung steigt.', 'error') end
    else
        notify(src, '/bestechung annehmen|ablehnen')
    end
    log('crime', citizenid, ('Bestechung #%d %s'):format(offer.id, decision))
end, false)

RegisterCommand('hehler', function(src, args)
    local citizenid = cid(src)
    local item = (args[1] or ''):lower()
    local amount = tonumber(args[2]) or 1
    if item == '' or amount <= 0 or amount > 100 then notify(src, '/hehler ITEM ANZAHL', 'error') return end
    if not nearLoc(src, Locations.hehler, 12) then
        notify(src, 'Du musst beim Hehler sein.', 'error')
        if Locations.hehler then TriggerClientEvent('eisenach_aktivitaeten:waypoint', src, Locations.hehler.x, Locations.hehler.y) end
        return
    end
    local price = MySQL.single.await([[SELECT f.*, i.label, i.sell_price FROM rp_fence_prices f
        JOIN rp_items i ON i.item_key = f.item_key WHERE f.item_key = ? AND f.active = 1]], { item })
    if not price then
        local rows = MySQL.query.await([[SELECT f.item_key, i.label FROM rp_fence_prices f
            JOIN rp_items i ON i.item_key = f.item_key WHERE f.active = 1 ORDER BY i.label]]) or {}
        local names = {}
        for _, r in ipairs(rows) do names[#names + 1] = r.item_key end
        notify(src, 'Hehler kauft: ' .. table.concat(names, ', '), 'inform') return
    end
    if not removeItem(src, item, amount) then notify(src, 'Item nicht im Inventar.', 'error') return end
    local unit = price.fixed_price and tonumber(price.fixed_price)
        or math.floor((tonumber(price.sell_price) or 0) * (tonumber(price.price_percent) or setting('fence_default_percent', 45)) / 100)
    local total = unit * amount
    addMoney(citizenid, 'cash', total, 'Hehler-Verkauf ' .. item)
    activityLog(nil, 'hehler_verkauf', citizenid, 'hehler', total, item, amount, price.label)
    notify(src, ('Hehler zahlt %s für %dx %s (Abschlag).'):format(money(total), amount, price.label), 'success')
end, false)

RegisterCommand('schwarzmarkt', function(src, args)
    local citizenid = cid(src)
    if not nearLoc(src, Locations.schwarzmarkt, 12) then
        notify(src, 'Du musst am Schwarzmarkt sein.', 'error')
        if Locations.schwarzmarkt then TriggerClientEvent('eisenach_aktivitaeten:waypoint', src, Locations.schwarzmarkt.x, Locations.schwarzmarkt.y) end
        return
    end
    local sub = (args[1] or 'liste'):lower()
    if sub == 'liste' then
        local rows = MySQL.query.await([[SELECT b.*, i.label FROM rp_blackmarket_items b
            JOIN rp_items i ON i.item_key = b.item_key WHERE b.active = 1 ORDER BY b.sort_order]]) or {}
        for _, r in ipairs(rows) do notify(src, ('%s: %s, Bestand %d (/schwarzmarkt kaufen %s)'):format(r.label, money(r.price), r.stock, r.item_key)) end
    elseif sub == 'kaufen' then
        local item = (args[2] or ''):lower()
        local row = MySQL.single.await([[SELECT b.*, i.label FROM rp_blackmarket_items b
            JOIN rp_items i ON i.item_key = b.item_key WHERE b.item_key = ? AND b.active = 1]], { item })
        if not row then notify(src, 'Item nicht am Schwarzmarkt.', 'error') return end
        local updated = MySQL.update.await('UPDATE rp_blackmarket_items SET stock = stock - 1 WHERE item_key = ? AND stock > 0', { item })
        if not updated or updated == 0 then notify(src, 'Ausverkauft.', 'error') return end
        if not removeMoney(citizenid, 'cash', tonumber(row.price), 'Schwarzmarkt ' .. item) then
            MySQL.update.await('UPDATE rp_blackmarket_items SET stock = stock + 1 WHERE item_key = ?', { item })
            notify(src, 'Nicht genug Bargeld.', 'error') return
        end
        if not addItem(src, item, 1) then
            MySQL.update.await('UPDATE rp_blackmarket_items SET stock = stock + 1 WHERE item_key = ?', { item })
            addMoney(citizenid, 'cash', tonumber(row.price), 'Schwarzmarkt Rückzahlung')
            notify(src, 'Inventar voll, Kauf rückgängig.', 'error') return
        end
        activityLog(nil, 'schwarzmarkt_besuch', citizenid, 'kauf', tonumber(row.price), item, 1, row.label)
        notify(src, ('Gekauft: %s für %s'):format(row.label, money(row.price)), 'success')
    else
        notify(src, '/schwarzmarkt liste|kaufen ITEM')
    end
end, false)

RegisterCommand('geldwaesche', function(src, args)
    -- Startet die SQL-Aktivität (markiertes Geld wird verbraucht).
    TriggerClientEvent('eisenach_aktivitaeten:startWithAppearance', src, 'geldwaesche')
end, false)

RegisterCommand('fahndung', function(src)
    local citizenid = cid(src)
    local row = MySQL.single.await('SELECT * FROM rp_wanted_levels WHERE citizenid = ?', { citizenid })
    if not row or tonumber(row.level) == 0 then notify(src, 'Keine Fahndung gegen dich.', 'success') return end
    notify(src, ('Fahndungslevel %d: %s (bis %s)'):format(row.level, row.reason, tostring(row.expires_at)), 'error')
end, false)

RegisterCommand('zeugen', function(src)
    local citizenid = cid(src)
    if not isPoliceOnDuty(citizenid) and not IsPlayerAceAllowed(src, 'eisenach.admin') then
        notify(src, 'Nur Polizei im Dienst.', 'error') return
    end
    local rows = MySQL.query.await([[SELECT * FROM rp_witness_reports ORDER BY id DESC LIMIT 10]]) or {}
    if #rows == 0 then notify(src, 'Keine Zeugenmeldungen.') return end
    for _, r in ipairs(rows) do
        notify(src, ('#%d %s %s %s: %s'):format(r.id, r.source, r.agency, r.city_name, r.description), 'inform')
    end
end, false)

RegisterCommand('spuren', function(src, args)
    local citizenid = cid(src)
    if not isPoliceOnDuty(citizenid) then notify(src, 'Nur Polizei im Dienst.', 'error') return end
    local c = coords(src)
    if (args[1] or ''):lower() == 'sammeln' then
        local trace = MySQL.single.await([[SELECT * FROM rp_crime_traces WHERE collected_at IS NULL
            AND (expires_at IS NULL OR expires_at > NOW()) AND ABS(x - ?) < 12 AND ABS(y - ?) < 12
            ORDER BY POW(x - ?,2) + POW(y - ?,2) LIMIT 1]], { c.x, c.y, c.x, c.y })
        if not trace then notify(src, 'Keine Spur in der Nähe.', 'error') return end
        local updated = MySQL.update.await([[UPDATE rp_crime_traces SET collected_by = ?, collected_at = NOW()
            WHERE id = ? AND collected_at IS NULL]], { citizenid, trace.id })
        if not updated or updated == 0 then notify(src, 'Spur schon gesichert.', 'error') return end
        MySQL.insert.await('INSERT INTO rp_evidence (label, description, secured_by) VALUES (?, ?, ?)',
            { trace.trace_type, trace.description .. ' Verdächtiger: ' .. (trace.citizenid or 'unbekannt'), citizenid })
        MySQL.insert.await([[INSERT INTO rp_mdt_reports
            (author_citizenid, subject_citizenid, title, body, priority, status)
            VALUES (?, ?, ?, ?, 1, 'offen')]],
            { citizenid, trace.citizenid or '',
              'Spur gesichert: ' .. trace.trace_type, trace.description })
        notify(src, ('Spur #%d gesichert und ins MDT übernommen.'):format(trace.id), 'success')
    else
        local rows = MySQL.query.await([[SELECT * FROM rp_crime_traces WHERE collected_at IS NULL
            AND (expires_at IS NULL OR expires_at > NOW()) AND ABS(x - ?) < 80 AND ABS(y - ?) < 80
            ORDER BY created_at DESC LIMIT 10]], { c.x, c.y }) or {}
        if #rows == 0 then notify(src, 'Keine offenen Spuren in der Nähe.') return end
        for _, r in ipairs(rows) do
            notify(src, ('Spur #%d %s: %s (/spuren sammeln)'):format(r.id, r.trace_type, r.description))
            TriggerClientEvent('eisenach_aktivitaeten:waypoint', src, r.x, r.y)
        end
    end
end, false)

RegisterCommand('festnehmen', function(src, args)
    local citizenid = cid(src)
    if not isPoliceOnDuty(citizenid) then notify(src, 'Nur Polizei im Dienst.', 'error') return end
    local target = tonumber(args[1])
    local targetCid = target and cid(target)
    local reason = cleanText(table.concat(args, ' ', 2), 300)
    if not targetCid then notify(src, '/festnehmen ID GRUND', 'error') return end
    if dist(coords(src), coords(target)) > setting('arrest_radius_m', 4) then notify(src, 'Ziel zu weit weg.', 'error') return end
    local wanted = MySQL.single.await('SELECT * FROM rp_wanted_levels WHERE citizenid = ?', { targetCid })
    local level = wanted and tonumber(wanted.level) or 0
    if reason == '' then reason = wanted and wanted.reason or 'Festnahme' end
    local fine = math.max(250, level * 750)
    local jailMinutes = math.max(10, level * 15)
    local bail = fine * 2
    -- Strafe aus letzter Crime-Aktivität, wenn vorhanden.
    local last = MySQL.single.await([[SELECT a.* FROM rp_activity_sessions s
        JOIN rp_activities a ON a.activity_key = s.activity_key
        JOIN rp_activity_participants p ON p.session_id = s.id AND p.citizenid = ?
        WHERE a.category = 'crime' ORDER BY s.id DESC LIMIT 1]], { targetCid })
    if last and tonumber(last.fine_max) > 0 then
        fine = math.random(math.floor(tonumber(last.fine_min)), math.floor(tonumber(last.fine_max)))
        jailMinutes = math.random(tonumber(last.jail_min), tonumber(last.jail_max))
        bail = fine * 2
        reason = reason .. ' (' .. last.label .. ')'
    end
    MySQL.insert.await('INSERT INTO rp_jail (citizenid, reason, minutes, bail) VALUES (?, ?, ?, ?)',
        { targetCid, reason, jailMinutes, bail })
    MySQL.insert.await('INSERT INTO rp_fines (citizenid, amount, reason, issued_by) VALUES (?, ?, ?, ?)',
        { targetCid, fine, reason, citizenid })
    MySQL.insert.await([[INSERT INTO rp_court_cases (defendant_citizenid, charge, status)
        VALUES (?, ?, 'offen')]], { targetCid, reason })
    MySQL.update.await('UPDATE rp_wanted_levels SET level = 0, reason = ? WHERE citizenid = ?', { 'Festgenommen: ' .. reason, targetCid })
    MySQL.update.await('UPDATE rp_warrants SET active = 0 WHERE citizenid = ?', { targetCid })
    local paid = removeMoney(targetCid, 'cash', fine, 'Bußgeld ' .. reason)
        or removeMoney(targetCid, 'balance', fine, 'Bußgeld ' .. reason)
    if not paid then
        pcall(function() exports.eisenach_player:CreateDebt(targetCid, 'bussgeld', 'Bußgeld ' .. reason, fine, 0, 12) end)
    end
    if last and tonumber(last.schufa_delta) ~= 0 then
        pcall(function() exports.eisenach_player:SchufaChange(targetCid, 'festnahme', tonumber(last.schufa_delta), 'Festnahme ' .. last.label) end)
    end
    local jailLoc = Locations.gefaengnis
    if jailLoc then TriggerClientEvent('eisenach_aktivitaeten:teleport', target, jailLoc.x, jailLoc.y, jailLoc.z) end
    notify(target, ('Festgenommen: %s. Haft %d Min, Kaution %s, Bußgeld %s%s, Gerichtstermin offen.'):format(
        reason, jailMinutes, money(bail), money(fine), paid and '' or ' als Schulden'), 'error')
    notify(src, ('Festnahme erledigt: Haft %d Min, Kaution %s, Bußgeld %s.'):format(jailMinutes, money(bail), money(fine)), 'success')
    log('crime', targetCid, ('Festnahme durch %s: %s'):format(citizenid, reason))
end, false)

-- Client meldet Schüsse/Schlägerei/Unfall/Verletzte. Server prüft Position,
-- Rate-Limit und Zeugen-Chance; NPC ruft dann 110/112 an.
RegisterNetEvent('eisenach_aktivitaeten:witnessEvent', function(eventType, data)
    local src = source
    local citizenid = cid(src)
    if not citizenid then return end
    local now = GetGameTimer()
    local key = src .. ':' .. tostring(eventType)
    if clientEventAt[key] and now - clientEventAt[key] < (Config.clientEventCooldownMs or 8000) then return end
    clientEventAt[key] = now
    local c = coords(src)
    if not c then return end
    local desc, plate, model, masked, weapon = appearanceText(data)
    if itemCount(src, 'maske') > 0 then masked = true end
    local city = nearestCity(c.x, c.y)
    if eventType == 'schuesse' then
        scheduleWitness({ agency = 'police', eventType = 'schuesse', citizenid = citizenid,
            description = 'Schüsse gehört/gesehen in ' .. city.name, suspectDescription = desc,
            suspectCount = 1, weapon = true, masked = masked, vehiclePlate = plate, vehicleModel = model,
            cityKey = city.city_key, x = c.x, y = c.y, z = c.z, priority = 1 })
        setWanted(citizenid, 2, 'Schüsse in der Öffentlichkeit')
    elseif eventType == 'schlaegerei' then
        scheduleWitness({ agency = 'police', eventType = 'schlaegerei', citizenid = citizenid,
            description = 'Schlägerei in ' .. city.name, suspectDescription = desc,
            suspectCount = 2, weapon = weapon, masked = masked, vehiclePlate = plate, vehicleModel = model,
            cityKey = city.city_key, x = c.x, y = c.y, z = c.z, priority = 2 })
    elseif eventType == 'unfall' then
        local startX, startY, startZ = c.x, c.y, c.z
        scheduleWitness({ agency = 'rettung', eventType = 'unfall', citizenid = citizenid,
            description = 'Unfall mit möglichem Verletzten in ' .. city.name, suspectDescription = desc,
            suspectCount = 1, weapon = false, masked = false, vehiclePlate = plate, vehicleModel = model,
            cityKey = city.city_key, x = startX, y = startY, z = startZ, priority = 1 })
        CreateThread(function()
            Wait(20000)
            local later = coords(src)
            if later and dist(later, { x = startX, y = startY, z = startZ }) > 120 then
                scheduleWitness({ agency = 'police', eventType = 'fahrerflucht', citizenid = citizenid,
                    chance = setting('witness_chance_accident', 75),
                    description = 'Unfall mit Fahrerflucht in ' .. city.name, suspectDescription = desc,
                    suspectCount = 1, weapon = false, masked = masked, vehiclePlate = plate, vehicleModel = model,
                    cityKey = city.city_key, x = startX, y = startY, z = startZ, priority = 1 })
                setWanted(citizenid, 3, 'Unfall mit Fahrerflucht')
            end
        end)
    elseif eventType == 'verletzte' then
        scheduleWitness({ agency = 'rettung', eventType = 'verletzte', citizenid = citizenid,
            description = 'Verletzte Person in ' .. city.name .. ', Rettung benötigt',
            suspectDescription = '', suspectCount = 1, weapon = false, masked = false,
            vehiclePlate = plate, vehicleModel = model,
            cityKey = city.city_key, x = c.x, y = c.y, z = c.z, priority = 1 })
    end
end)

exports('PoliceOnline', policeOnline)
exports('ScheduleWitness', scheduleWitness)
exports('SetWanted', setWanted)

-- Neutrale Spezialsysteme (Auktion, Lotterie, Casino, Dating, Garten, Fahrrad).

local function settleAuctions()
    local rows = MySQL.query.await([[SELECT * FROM rp_auction_listings
        WHERE status = 'offen' AND ends_at <= NOW() ORDER BY ends_at LIMIT 20]]) or {}
    for _, row in ipairs(rows) do
        local claimed = MySQL.update.await([[UPDATE rp_auction_listings SET status = 'abgeschlossen', settled_at = NOW()
            WHERE id = ? AND status = 'offen']], { row.id })
        if claimed and claimed > 0 then
            if row.highest_bidder and tonumber(row.current_bid) > 0 then
                local fee = math.floor(tonumber(row.current_bid) * setting('auction_fee_percent', 5) / 100)
                addMoney(row.seller_citizenid, 'balance', tonumber(row.current_bid) - fee, 'Auktion #' .. row.id)
                local buyerSrc = srcByCid(row.highest_bidder)
                if buyerSrc then
                    if not addItem(buyerSrc, row.item_key, tonumber(row.amount)) then
                        notify(buyerSrc, 'Auktion gewonnen, aber Inventar voll. Item bleibt beim Auktionshaus (Support).', 'error')
                    else
                        notify(buyerSrc, ('Auktion #%d gewonnen: %dx %s'):format(row.id, row.amount, row.item_key), 'success')
                    end
                end
                activityLog(nil, 'auktionen', row.highest_bidder, 'auktion_gewonnen', tonumber(row.current_bid), row.item_key, tonumber(row.amount), '')
            else
                local sellerSrc = srcByCid(row.seller_citizenid)
                if sellerSrc then addItem(sellerSrc, row.item_key, tonumber(row.amount)) end
            end
        end
    end
end

local function ensureLottery()
    local draw = MySQL.single.await("SELECT * FROM rp_lottery_draws WHERE status = 'offen' ORDER BY draw_at LIMIT 1")
    if draw then return draw end
    local id = MySQL.insert.await([[INSERT INTO rp_lottery_draws (jackpot, ticket_price, draw_at)
        VALUES (?, ?, DATE_ADD(NOW(), INTERVAL ? HOUR))]],
        { setting('lottery_jackpot_start', 5000), setting('lottery_ticket_price', 10), setting('lottery_draw_hours', 24) })
    return MySQL.single.await('SELECT * FROM rp_lottery_draws WHERE id = ?', { id })
end

local function settleLottery()
    local draws = MySQL.query.await([[SELECT * FROM rp_lottery_draws
        WHERE status = 'offen' AND draw_at <= NOW() ORDER BY draw_at LIMIT 5]]) or {}
    for _, draw in ipairs(draws) do
        local winning = math.random(1, 1000)
        local claimed = MySQL.update.await([[UPDATE rp_lottery_draws SET status = 'gezogen', winning_number = ?
            WHERE id = ? AND status = 'offen']], { winning, draw.id })
        if claimed and claimed > 0 then
            local winners = MySQL.query.await('SELECT * FROM rp_lottery_tickets WHERE draw_id = ? AND number = ?', { draw.id, winning }) or {}
            local share = #winners > 0 and math.floor(tonumber(draw.jackpot) / #winners) or 0
            for _, ticket in ipairs(winners) do
                MySQL.update.await('UPDATE rp_lottery_tickets SET won_amount = ? WHERE id = ?', { share, ticket.id })
                addMoney(ticket.citizenid, 'balance', share, 'Lotterie Gewinn')
                local wSrc = srcByCid(ticket.citizenid)
                if wSrc then notify(wSrc, ('Lotterie gewonnen: Zahl %d, %s'):format(winning, money(share)), 'success') end
            end
            log('aktivitaeten', '', ('Lotterie #%d Zahl %d Gewinner %d Jackpot %s'):format(draw.id, winning, #winners, money(draw.jackpot)))
            ensureLottery()
        end
    end
end

CreateThread(function()
    while true do
        Wait(60000)
        if ready then settleAuctions() settleLottery() end
    end
end)

RegisterCommand('auktion', function(src, args)
    local citizenid = cid(src)
    local sub = (args[1] or 'liste'):lower()
    if sub == 'liste' then
        local rows = MySQL.query.await([[SELECT * FROM rp_auction_listings WHERE status = 'offen'
            ORDER BY ends_at LIMIT 15]]) or {}
        if #rows == 0 then notify(src, 'Keine offenen Auktionen. Einstellen: /auktion einstellen ITEM PREIS') return end
        for _, r in ipairs(rows) do
            notify(src, ('#%d %dx %s, Gebot %s, Ende %s (/auktion bieten %d BETRAG)'):format(
                r.id, r.amount, r.item_key, money(math.max(tonumber(r.current_bid), tonumber(r.start_price))), tostring(r.ends_at), r.id))
        end
    elseif sub == 'einstellen' then
        local item = (args[2] or ''):lower()
        local price = tonumber(args[3])
        if item == '' or not price or price <= 0 then notify(src, '/auktion einstellen ITEM PREIS', 'error') return end
        if not nearLoc(src, Locations.auktionshaus_eisenach, 15) then notify(src, 'Nur im Auktionshaus Eisenach.', 'error') return end
        if not removeItem(src, item, 1) then notify(src, 'Item nicht im Inventar.', 'error') return end
        local id = MySQL.insert.await([[INSERT INTO rp_auction_listings
            (seller_citizenid, item_key, amount, start_price, ends_at)
            VALUES (?, ?, 1, ?, DATE_ADD(NOW(), INTERVAL ? HOUR))]],
            { citizenid, item, price, setting('auction_duration_hours', 6) })
        notify(src, ('Auktion #%d eingestellt: %s ab %s'):format(id, item, money(price)), 'success')
    elseif sub == 'bieten' then
        local id, amount = tonumber(args[2]), tonumber(args[3])
        local row = id and MySQL.single.await("SELECT * FROM rp_auction_listings WHERE id = ? AND status = 'offen' AND ends_at > NOW()", { id })
        if not row or not amount then notify(src, '/auktion bieten ID BETRAG', 'error') return end
        if row.seller_citizenid == citizenid then notify(src, 'Nicht auf eigene Auktion bieten.', 'error') return end
        local minBid = math.max(tonumber(row.start_price), tonumber(row.current_bid) + 1)
        if amount < minBid then notify(src, ('Mindestgebot: %s'):format(money(minBid)), 'error') return end
        if not removeMoney(citizenid, 'balance', amount, 'Auktionsgebot #' .. id) then notify(src, 'Nicht genug Geld auf dem Konto.', 'error') return end
        local updated = MySQL.update.await([[UPDATE rp_auction_listings SET current_bid = ?, highest_bidder = ?
            WHERE id = ? AND status = 'offen' AND current_bid < ?]], { amount, citizenid, id, amount })
        if not updated or updated == 0 then
            addMoney(citizenid, 'balance', amount, 'Auktionsgebot Rückzahlung')
            notify(src, 'Du wurdest überboten.', 'error') return
        end
        if row.highest_bidder then addMoney(row.highest_bidder, 'balance', tonumber(row.current_bid), 'Auktionsgebot Rückzahlung') end
        MySQL.insert.await('INSERT INTO rp_auction_bids (listing_id, bidder_citizenid, amount) VALUES (?, ?, ?)', { id, citizenid, amount })
        notify(src, ('Gebot gesetzt: %s auf Auktion #%d'):format(money(amount), id), 'success')
    else
        notify(src, '/auktion liste|einstellen ITEM PREIS|bieten ID BETRAG')
    end
end, false)

RegisterCommand('lotterie', function(src, args)
    local citizenid = cid(src)
    local sub = (args[1] or 'status'):lower()
    local draw = ensureLottery()
    if sub == 'kaufen' then
        local number = tonumber(args[2]) or math.random(1, 1000)
        if number < 1 or number > 1000 then notify(src, 'Zahl 1-1000.', 'error') return end
        local price = tonumber(draw.ticket_price)
        if not payFee(citizenid, price, 'Lotterie-Los') then notify(src, 'Nicht genug Geld.', 'error') return end
        MySQL.insert.await('INSERT INTO rp_lottery_tickets (draw_id, citizenid, number, price) VALUES (?, ?, ?, ?)',
            { draw.id, citizenid, number, price })
        MySQL.update.await('UPDATE rp_lottery_draws SET jackpot = jackpot + ? WHERE id = ?', { math.floor(price * 0.7), draw.id })
        addItem(src, 'lotterie_los', 1)
        notify(src, ('Los gekauft: Zahl %d, Ziehung %s, Jackpot steigt.'):format(number, tostring(draw.draw_at)), 'success')
    else
        notify(src, ('Lotterie #%d: Jackpot %s, Los %s, Ziehung %s. /lotterie kaufen [ZAHL]'):format(
            draw.id, money(draw.jackpot), money(draw.ticket_price), tostring(draw.draw_at)))
    end
end, false)

RegisterCommand('casino', function(src, args)
    local citizenid = cid(src)
    if not nearLoc(src, Locations.casino_eisenach, 15) then notify(src, 'Nur im Casino Eisenach.', 'error') return end
    local bet = tonumber(args[1])
    local choice = (args[2] or ''):lower()
    if not bet or bet < setting('casino_min_bet', 5) or bet > setting('casino_max_bet', 500) then
        notify(src, ('/casino BETRAG rot|schwarz|ZAHL (Einsatz %s-%s)'):format(
            money(setting('casino_min_bet', 5)), money(setting('casino_max_bet', 500))), 'error') return
    end
    local numberChoice = tonumber(choice)
    if choice ~= 'rot' and choice ~= 'schwarz' and not (numberChoice and numberChoice >= 0 and numberChoice <= 36) then
        notify(src, 'Wahl: rot, schwarz oder Zahl 0-36.', 'error') return
    end
    if not removeMoney(citizenid, 'cash', bet, 'Casino Einsatz') then notify(src, 'Nicht genug Bargeld.', 'error') return end
    local resultNumber = math.random(0, 36)
    local reds = { [1]=1,[3]=1,[5]=1,[7]=1,[9]=1,[12]=1,[14]=1,[16]=1,[18]=1,[19]=1,[21]=1,[23]=1,[25]=1,[27]=1,[30]=1,[32]=1,[34]=1,[36]=1 }
    local resultColor = resultNumber == 0 and 'gruen' or (reds[resultNumber] and 'rot' or 'schwarz')
    local payout = 0
    if numberChoice and numberChoice == resultNumber then payout = bet * 35
    elseif choice == resultColor then payout = math.floor(bet * 2 * (100 - setting('casino_house_edge_percent', 5)) / 100) end
    if payout > 0 then addMoney(citizenid, 'cash', payout, 'Casino Gewinn') end
    MySQL.insert.await([[INSERT INTO rp_casino_plays (citizenid, bet, choice, result, payout)
        VALUES (?, ?, ?, ?, ?)]], { citizenid, bet, choice, resultNumber .. ' ' .. resultColor, payout })
    activityLog(nil, 'casino_light', citizenid, 'casino', payout - bet, 'casino_chip', 0, choice)
    notify(src, ('Roulette: %d %s. %s'):format(resultNumber, resultColor,
        payout > 0 and ('Gewinn ' .. money(payout)) or ('Verloren ' .. money(bet))), payout > 0 and 'success' or 'error')
end, false)

RegisterCommand('dating', function(src, args)
    local citizenid = cid(src)
    local sub = (args[1] or 'liste'):lower()
    if sub == 'profil' then
        local text = cleanText(table.concat(args, ' ', 2), 400)
        if #text < 5 then notify(src, '/dating profil TEXT (keine echten Daten!)', 'error') return end
        MySQL.query.await([[INSERT INTO rp_dating_profiles (citizenid, profile_text, visible)
            VALUES (?, ?, 1) ON DUPLICATE KEY UPDATE profile_text = VALUES(profile_text), visible = 1]],
            { citizenid, text })
        notify(src, 'Dating-Profil gespeichert. /dating liste', 'success')
    elseif sub == 'liste' then
        local rows = MySQL.query.await([[SELECT d.*, c.firstname, c.lastname FROM rp_dating_profiles d
            JOIN rp_characters c ON c.citizenid = d.citizenid
            WHERE d.visible = 1 AND d.citizenid <> ? ORDER BY d.updated_at DESC LIMIT 15]], { citizenid }) or {}
        if #rows == 0 then notify(src, 'Keine Profile. /dating profil TEXT') return end
        for _, r in ipairs(rows) do
            notify(src, ('%s %s (%s): %s | /dating like %s'):format(r.firstname, r.lastname, r.citizenid, r.profile_text, r.citizenid))
        end
    elseif sub == 'like' then
        local targetCid = cleanText(args[2] or '', 32)
        if targetCid == '' or targetCid == citizenid then notify(src, '/dating like CITIZENID', 'error') return end
        MySQL.query.await('INSERT IGNORE INTO rp_dating_likes (from_citizenid, to_citizenid) VALUES (?, ?)', { citizenid, targetCid })
        local mutual = MySQL.single.await('SELECT 1 AS ok FROM rp_dating_likes WHERE from_citizenid = ? AND to_citizenid = ?', { targetCid, citizenid })
        notify(src, mutual and 'Match! Ihr habt euch gegenseitig geliked. Verabredet euch im RP.' or 'Like gesendet.', 'success')
        local targetSrc = srcByCid(targetCid)
        if targetSrc and mutual then notify(targetSrc, 'Dating-Match! Jemand hat dich zurück geliked.', 'success') end
    elseif sub == 'aus' then
        MySQL.update.await('UPDATE rp_dating_profiles SET visible = 0 WHERE citizenid = ?', { citizenid })
        notify(src, 'Dating-Profil ausgeblendet.', 'success')
    else
        notify(src, '/dating profil TEXT|liste|like CITIZENID|aus')
    end
end, false)

RegisterCommand('garten', function(src, args)
    local citizenid = cid(src)
    local sub = (args[1] or 'status'):lower()
    if not nearLoc(src, Locations.garten_eisenach, 20) then notify(src, 'Nur im Gemeinschaftsgarten Eisenach.', 'error') return end
    local plot = MySQL.single.await('SELECT * FROM rp_garden_plots WHERE citizenid = ? AND plot_key = ?', { citizenid, 'garten_eisenach' })
    if sub == 'pflanzen' then
        if plot and plot.crop_item ~= '' then notify(src, 'Beet schon bepflanzt. /garten status', 'error') return end
        if not removeItem(src, 'saatgut', 1) then notify(src, 'Du brauchst Saatgut.', 'error') return end
        local grow = setting('garden_grow_minutes', 30)
        if itemCount(src, 'duenger') > 0 and removeItem(src, 'duenger', 1) then grow = math.max(5, math.floor(grow / 2)) end
        MySQL.query.await([[INSERT INTO rp_garden_plots (citizenid, plot_key, crop_item, planted_at, ready_at, watered)
            VALUES (?, 'garten_eisenach', 'gemuese', NOW(), DATE_ADD(NOW(), INTERVAL ? MINUTE), 1)
            ON DUPLICATE KEY UPDATE crop_item = 'gemuese', planted_at = NOW(),
            ready_at = DATE_ADD(NOW(), INTERVAL ? MINUTE), watered = 1]], { citizenid, grow, grow })
        notify(src, ('Gepflanzt. Ernte in %d Minuten mit /garten ernten.'):format(grow), 'success')
    elseif sub == 'ernten' then
        if not plot or plot.crop_item == '' then notify(src, 'Nichts gepflanzt.', 'error') return end
        local readyRow = MySQL.single.await('SELECT ready_at <= NOW() AS ready FROM rp_garden_plots WHERE citizenid = ?', { citizenid })
        if not readyRow or tonumber(readyRow.ready) ~= 1 then notify(src, ('Noch nicht reif. Fertig: %s'):format(tostring(plot.ready_at)), 'error') return end
        local amount = math.random(2, 5)
        if not addItem(src, 'gemuese', amount) then notify(src, 'Inventar voll.', 'error') return end
        if math.random(1, 100) <= 35 then addItem(src, 'blumen', 1) end
        MySQL.update.await("UPDATE rp_garden_plots SET crop_item = '', planted_at = NULL, ready_at = NULL WHERE citizenid = ?", { citizenid })
        notify(src, ('Ernte: %dx Gemüse.'):format(amount), 'success')
    else
        if not plot or plot.crop_item == '' then notify(src, 'Beet leer. /garten pflanzen (Saatgut nötig)')
        else notify(src, ('Beet: %s, fertig %s. /garten ernten'):format(plot.crop_item, tostring(plot.ready_at))) end
    end
end, false)

RegisterCommand('fahrradverleih', function(src, args)
    local citizenid = cid(src)
    local sub = (args[1] or ''):lower()
    if not nearLoc(src, Locations.fahrradverleih_bahnhof, 15) then notify(src, 'Nur am Fahrradverleih Bahnhof.', 'error') return end
    if sub == 'mieten' then
        local total = setting('bike_rental_fee', 15) + setting('bike_rental_deposit', 50)
        if not payFee(citizenid, total, 'Fahrradverleih') then notify(src, ('Nicht genug Geld: %s inkl. Kaution'):format(money(total)), 'error') return end
        addItem(src, 'fahrrad_ticket', 1)
        TriggerClientEvent('eisenach_aktivitaeten:spawnBike', src)
        notify(src, ('Fahrrad gemietet. Gebühr %s, Kaution %s bei /fahrradverleih zurueck.'):format(
            money(setting('bike_rental_fee', 15)), money(setting('bike_rental_deposit', 50))), 'success')
    elseif sub == 'zurueck' then
        if not removeItem(src, 'fahrrad_ticket', 1) then notify(src, 'Kein Fahrrad-Ticket.', 'error') return end
        addMoney(citizenid, 'cash', setting('bike_rental_deposit', 50), 'Fahrrad-Kaution zurück')
        notify(src, 'Fahrrad zurückgegeben, Kaution erstattet.', 'success')
    else
        notify(src, '/fahrradverleih mieten|zurueck')
    end
end, false)

RegisterCommand('flohmarkt', function(src, args)
    local citizenid = cid(src)
    local item = (args[1] or ''):lower()
    local price = tonumber(args[2])
    if item == '' or not price or price <= 0 then notify(src, '/flohmarkt ITEM PREIS (stellt auf Marktplatz)', 'error') return end
    if not nearLoc(src, Locations.flohmarkt_eisenach, 15) and not nearLoc(src, Locations.flohmarkt_gotha, 15) then
        notify(src, 'Nur am Flohmarkt Eisenach/Gotha.', 'error') return
    end
    if not removeItem(src, item, 1) then notify(src, 'Item nicht im Inventar.', 'error') return end
    local id = MySQL.insert.await([[INSERT INTO rp_market_listings (seller_citizenid, item, label, price, status)
        VALUES (?, ?, ?, ?, 'offen')]], { citizenid, item, item, price })
    notify(src, ('Flohmarkt-Angebot #%d: %s für %s. Käufer über /marktplatz.'):format(id, item, money(price)), 'success')
end, false)
