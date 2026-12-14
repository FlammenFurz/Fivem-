-- Eisenach RP v20 Unwetter/Katastrophen: Sturm bis Stromausfall,
-- Warnstufen, Sirenen/Handy-Warnung, Einsaetze Feuerwehr/Rettung/Polizei,
-- Strassensperren, Schaeden, Evakuierung. Alles SQL, 100% Selfmade.
local TITLE = 'Unwetter Eisenach RP'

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
local function isAdmin(src)
    return src == 0 or IsPlayerAceAllowed(src, 'eisenach.admin')
end

local function activeEvent()
    return MySQL.single.await([[
        SELECT e.id, e.disaster_key, e.area, e.warn_level, e.started_at, e.ends_at,
               t.label, t.gta_weather, t.wind_speed, t.rain_level, t.blackout, t.advice
        FROM rp_disaster_events e
        JOIN rp_disaster_types t ON t.disaster_key = e.disaster_key
        WHERE e.status = 'active' ORDER BY e.id DESC LIMIT 1]])
end

local function broadcastWarning(ev, message)
    MySQL.insert.await(
        'INSERT INTO rp_disaster_warnings (event_id, warn_level, message) VALUES (?, ?, ?)',
        { ev and ev.id or nil, ev and ev.warn_level or 1, message })
    TriggerClientEvent('unwetter:warning', -1, {
        warn_level = ev and ev.warn_level or 1,
        label = ev and ev.label or 'Unwetterwarnung',
        message = message, event = ev,
    })
end

local function createDispatches(ev)
    -- Einsaetze fuer Feuerwehr, Rettung und Polizei in der Leitstelle
    local zones = MySQL.query.await([[
        SELECT label, area, x, y, z FROM rp_disaster_zones
        WHERE active = 1 AND (disaster_key IS NULL OR disaster_key = ?)
          AND (area = ? OR ? = 'alle')
        ORDER BY sort_order LIMIT 6]], { ev.disaster_key, ev.area, ev.area }) or {}
    local agencies = { 'fire', 'ambulance', 'police' }
    for _, agency in ipairs(agencies) do
        for _, z in ipairs(zones) do
            MySQL.insert.await([[
                INSERT INTO rp_dispatch_calls (agency, description, priority, x, y, z, status)
                VALUES (?, ?, 1, ?, ?, ?, 'offen')]],
                { agency, ('KATASTROPHE %s (Warnstufe %s): %s, %s'):format(
                    ev.label, ev.warn_level, z.label, z.area), z.x, z.y, z.z })
        end
    end
    return zones
end

local function createDamage(ev, zones)
    for _, z in ipairs(zones or {}) do
        local amount = math.random(
            math.floor(setting('disaster_damage_min', 500)),
            math.floor(setting('disaster_damage_max', 25000)))
        MySQL.insert.await(
            'INSERT INTO rp_disaster_damage (event_id, zone_label, area, damage_euro) VALUES (?, ?, ?, ?)',
            { ev.id, z.label, z.area, amount })
    end
end

local function startDisaster(src, key, area)
    local typ = MySQL.single.await(
        'SELECT * FROM rp_disaster_types WHERE disaster_key = ? AND active = 1', { key })
    if not typ then
        local rows = MySQL.query.await(
            'SELECT disaster_key, label FROM rp_disaster_types WHERE active = 1 ORDER BY warn_level, sort_order') or {}
        local list = {}
        for _, r in ipairs(rows) do list[#list + 1] = r.disaster_key end
        notify(src, 'Nutzung: /katastrophe ART [eisenach|gotha|alle] | Arten: ' .. table.concat(list, ', '), 'error')
        return
    end
    area = (area or 'alle'):lower()
    if area ~= 'eisenach' and area ~= 'gotha' and area ~= 'alle' then area = 'alle' end
    local existing = activeEvent()
    if existing then
        MySQL.update.await(
            "UPDATE rp_disaster_events SET status = 'ended', ended_at = NOW() WHERE id = ?", { existing.id })
    end
    local duration = tonumber(typ.duration_minutes) or 30
    local id = MySQL.insert.await([[
        INSERT INTO rp_disaster_events (disaster_key, area, warn_level, status, started_by, ends_at)
        VALUES (?, ?, ?, 'active', ?, DATE_ADD(NOW(), INTERVAL ? MINUTE))]],
        { key, area, typ.warn_level, cid(src) or 'system', duration })
    local ev = activeEvent()
    if not ev then notify(src, 'Katastrophe konnte nicht gestartet werden.', 'error') return end
    ev.id = id or ev.id
    local zones = createDispatches(ev)
    createDamage(ev, zones)
    broadcastWarning(ev, ('%s in %s! %s Sirenen und Handy-Warnung aktiv. Sperren: /sperren, Evakuierung: /evakuieren')
        :format(ev.label, area == 'alle' and 'Eisenach und Gotha' or area, ev.advice or ''))
    TriggerClientEvent('unwetter:apply', -1, ev)
    notify(src, ('Katastrophe gestartet: %s, Warnstufe %s, Gebiet %s, %d Zonen, Einsaetze erstellt.')
        :format(ev.label, ev.warn_level, area, #zones), 'success')
end

local function endDisaster(src)
    local ev = activeEvent()
    if not ev then notify(src, 'Keine aktive Katastrophe.', 'error') return end
    MySQL.update.await(
        "UPDATE rp_disaster_events SET status = 'ended', ended_at = NOW() WHERE id = ?", { ev.id })
    MySQL.update.await(
        "UPDATE rp_dispatch_calls SET status = 'erledigt' WHERE status = 'offen' AND description LIKE 'KATASTROPHE %'")
    TriggerClientEvent('unwetter:apply', -1, nil)
    broadcastWarning({ id = ev.id, warn_level = 1, label = 'Entwarnung' },
        ('Entwarnung: %s ist vorbei. Sperren werden aufgehoben, Schaeden bitte mit /schadenmelden melden.'):format(ev.label))
    notify(src, 'Katastrophe beendet: ' .. ev.label, 'success')
end

RegisterCommand('unwetter', function(src)
    TriggerClientEvent('unwetter:menu', src, { event = activeEvent() })
end, false)
RegisterCommand('unwetterlage', function(src)
    local ev = activeEvent()
    if ev then
        notify(src, ('AKTIV: %s, Warnstufe %s, Gebiet %s. %s'):format(ev.label, ev.warn_level, ev.area, ev.advice or ''), 'error')
    else
        notify(src, 'Keine aktive Katastrophe. Warnstufen: /warnstufe', 'success')
    end
    TriggerClientEvent('unwetter:menu', src, { event = ev })
end, false)

RegisterCommand('warnstufe', function(src)
    local rows = MySQL.query.await(
        'SELECT warn_level, label, advice FROM rp_disaster_warn_levels WHERE active = 1 ORDER BY warn_level') or {}
    TriggerClientEvent('unwetter:levels', src, rows)
end, false)

RegisterCommand('sperren', function(src)
    local ev = activeEvent()
    local rows = {}
    if ev then
        rows = MySQL.query.await([[
            SELECT label, area, kind, radius FROM rp_disaster_zones
            WHERE active = 1 AND (disaster_key IS NULL OR disaster_key = ?)
              AND (area = ? OR ? = 'alle')
            ORDER BY sort_order]], { ev.disaster_key, ev.area, ev.area }) or {}
    end
    TriggerClientEvent('unwetter:zones', src, rows)
end, false)

RegisterCommand('evakuieren', function(src)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    local ev = activeEvent()
    if not ev then notify(src, 'Keine Evakuierung noetig, keine aktive Katastrophe.', 'error') return end
    local ped = GetPlayerPed(src)
    local pos = ped ~= 0 and GetEntityCoords(ped) or vector3(0, 0, 0)
    local zones = MySQL.query.await([[
        SELECT label, area, x, y, z, radius FROM rp_disaster_zones
        WHERE active = 1 AND kind IN ('sperre','evakuierung')
          AND (disaster_key IS NULL OR disaster_key = ?)
          AND (area = ? OR ? = 'alle')]], { ev.disaster_key, ev.area, ev.area }) or {}
    local inZone = nil
    for _, z in ipairs(zones) do
        if #(pos - vector3(tonumber(z.x), tonumber(z.y), tonumber(z.z))) <= (tonumber(z.radius) or 100) then
            inZone = z break
        end
    end
    if not inZone then
        notify(src, 'Du bist in keiner Gefahrenzone. Sperren: /sperren', 'error') return
    end
    local point = MySQL.single.await([[
        SELECT label, area, x, y, z FROM rp_disaster_zones
        WHERE active = 1 AND kind = 'sammelpunkt' AND (area = ? OR ? = 'alle')
        ORDER BY sort_order LIMIT 1]], { inZone.area, ev.area })
    if not point then notify(src, 'Kein Sammelpunkt gefunden, bitte 112 anrufen.', 'error') return end
    MySQL.insert.await(
        'INSERT INTO rp_disaster_evacuees (event_id, citizenid, zone_label, safe_point) VALUES (?, ?, ?, ?)',
        { ev.id, c, inZone.label, point.label })
    TriggerClientEvent('unwetter:evacuate', src, point)
    notify(src, ('Evakuiert aus %s zum Sammelpunkt %s.'):format(inZone.label, point.label), 'success')
end, false)

RegisterCommand('schadenmelden', function(src, args)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    local text = table.concat(args, ' ')
    if text == '' then
        local rows = MySQL.query.await([[
            SELECT zone_label, area, damage_euro, repaired FROM rp_disaster_damage
            ORDER BY created_at DESC LIMIT 10]]) or {}
        if #rows == 0 then notify(src, 'Keine Schaeden gemeldet. Melden: /schadenmelden TEXT') return end
        for _, r in ipairs(rows) do
            notify(src, ('Schaden %s (%s): %s Euro%s'):format(
                r.zone_label, r.area, r.damage_euro, tonumber(r.repaired) == 1 and ', repariert' or ''))
        end
        return
    end
    if #text > 200 then text = text:sub(1, 200) end
    local ev = activeEvent()
    local ped = GetPlayerPed(src)
    local pos = ped ~= 0 and GetEntityCoords(ped) or vector3(0, 0, 0)
    MySQL.insert.await(
        'INSERT INTO rp_disaster_damage (event_id, zone_label, area, damage_euro, reported_by) VALUES (?, ?, ?, 0, ?)',
        { ev and ev.id or nil, text, ev and ev.area or 'eisenach', c })
    MySQL.insert.await([[
        INSERT INTO rp_dispatch_calls (agency, caller_citizenid, description, priority, x, y, z, status)
        VALUES ('fire', ?, ?, 2, ?, ?, ?, 'offen')]],
        { c, 'Schadensmeldung Unwetter: ' .. text, pos.x, pos.y, pos.z })
    notify(src, 'Schaden gemeldet, Feuerwehr ist informiert.', 'success')
end, false)

RegisterCommand('katastrophe', function(src, args)
    if not isAdmin(src) then notify(src, 'Nur Admin+.', 'error') return end
    startDisaster(src, (args[1] or ''):lower(), args[2])
end, false)

RegisterCommand('katastropheende', function(src)
    if not isAdmin(src) then notify(src, 'Nur Admin+.', 'error') return end
    endDisaster(src)
end, false)

RegisterCommand('unwetterwarnung', function(src, args)
    if not isAdmin(src) then notify(src, 'Nur Admin+.', 'error') return end
    local text = table.concat(args, ' ')
    if text == '' then notify(src, 'Nutzung: /unwetterwarnung TEXT', 'error') return end
    broadcastWarning(activeEvent(), text)
    notify(src, 'Warnung an alle gesendet (Sirene + Handy).', 'success')
end, false)

-- Ablauf: aktive Katastrophe nach SQL-Dauer automatisch beenden,
-- Zufalls-Unwetter nur wenn in SQL aktiviert.
CreateThread(function()
    while true do
        Wait(60000)
        local ok, ev = pcall(activeEvent)
        if ok and ev and ev.ends_at then
            local expired = MySQL.scalar.await(
                "SELECT COUNT(*) FROM rp_disaster_events WHERE id = ? AND status = 'active' AND ends_at <= NOW()",
                { ev.id }) or 0
            if expired > 0 then endDisaster(0) end
        elseif ok and not ev and setting('disaster_random_enabled', 0) == 1 then
            if math.random(1, 100) <= setting('disaster_random_chance_percent', 2) then
                local row = MySQL.single.await(
                    'SELECT disaster_key FROM rp_disaster_types WHERE active = 1 AND warn_level <= 3 ORDER BY RAND() LIMIT 1')
                if row then startDisaster(0, row.disaster_key, 'alle') end
            end
        end
    end
end)

AddEventHandler('playerJoining', function()
    local src = source
    CreateThread(function()
        Wait(5000)
        local ev = activeEvent()
        if ev then
            TriggerClientEvent('unwetter:warning', src, {
                warn_level = ev.warn_level, label = ev.label,
                message = ('Aktive Katastrophe: %s in %s. %s'):format(ev.label, ev.area, ev.advice or ''),
                event = ev,
            })
        end
    end)
end)
