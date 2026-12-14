-- Eisenach RP v19 Stadt-Dynamik: Wetterwechsel/Vorhersage, Verkehrslage,
-- dynamische Marktpreise + Preisalarm. Alles SQL, serverseitig geprueft,
-- nur Spielgeld-Anzeige (kein Kauf hier), 100% Selfmade.
local TITLE = 'Stadtlage Eisenach RP'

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

local function currentState()
    return MySQL.single.await([[
        SELECT s.id, s.weather_key, w.label, w.gta_weather AS weather, w.temperature,
               w.wind_kmh, w.rain_chance, s.traffic_label, s.traffic_vehicle,
               s.traffic_ped, s.updated_at
        FROM rp_city_state s
        JOIN rp_weather_types w ON w.weather_key = s.weather_key
        WHERE s.id = 1]])
end

local function broadcastState()
    local state = currentState()
    if state then TriggerClientEvent('stadt_dynamik:apply', -1, state) end
    return state
end

local function pickWeather()
    local rows = MySQL.query.await(
        'SELECT weather_key, weight FROM rp_weather_types WHERE active = 1 ORDER BY sort_order') or {}
    local total = 0
    for _, r in ipairs(rows) do total = total + math.max(0, tonumber(r.weight) or 0) end
    if total <= 0 then return nil end
    local roll = math.random(1, total)
    for _, r in ipairs(rows) do
        roll = roll - math.max(0, tonumber(r.weight) or 0)
        if roll <= 0 then return r.weather_key end
    end
    return rows[#rows] and rows[#rows].weather_key or nil
end

local function rotateCity(manual)
    local weatherKey = pickWeather()
    if not weatherKey then return nil end
    local traffic = MySQL.single.await(
        'SELECT traffic_label, traffic_vehicle, traffic_ped FROM rp_traffic_levels WHERE active = 1 ORDER BY RAND() LIMIT 1')
    if not traffic then return nil end
    MySQL.update.await([[
        UPDATE rp_city_state
        SET weather_key = ?, traffic_label = ?, traffic_vehicle = ?, traffic_ped = ?, updated_at = NOW()
        WHERE id = 1]],
        { weatherKey, traffic.traffic_label, traffic.traffic_vehicle, traffic.traffic_ped })
    MySQL.insert.await(
        'INSERT INTO rp_city_state_log (weather_key, traffic_label, manual) VALUES (?, ?, ?)',
        { weatherKey, traffic.traffic_label, manual and 1 or 0 })
    -- Vorhersage neu wuerfeln: Slots bleiben, Wetter je Slot aus SQL-Gewichten
    local slots = MySQL.query.await(
        'SELECT id FROM rp_weather_forecast WHERE active = 1 ORDER BY sort_order') or {}
    for _, slot in ipairs(slots) do
        local key = pickWeather()
        if key then
            MySQL.update.await('UPDATE rp_weather_forecast SET weather_key = ?, updated_at = NOW() WHERE id = ?',
                { key, slot.id })
        end
    end
    return broadcastState()
end

local function updatePrices()
    local maxChange = math.max(1, math.floor(setting('dynamic_price_max_change_percent', 8)))
    local minPercent = math.max(10, math.floor(setting('dynamic_price_min_percent', 60)))
    local maxPercent = math.max(minPercent, math.floor(setting('dynamic_price_max_percent', 160)))
    local rows = MySQL.query.await(
        'SELECT item_key, base_price, current_price FROM rp_dynamic_prices WHERE active = 1') or {}
    for _, r in ipairs(rows) do
        local base = tonumber(r.base_price) or 0
        local current = tonumber(r.current_price) or base
        if base > 0 then
            local change = math.random(-maxChange, maxChange) / 100.0
            local nextPrice = current * (1.0 + change)
            local floorPrice = base * minPercent / 100.0
            local ceilPrice = base * maxPercent / 100.0
            if nextPrice < floorPrice then nextPrice = floorPrice end
            if nextPrice > ceilPrice then nextPrice = ceilPrice end
            nextPrice = math.floor(nextPrice * 100 + 0.5) / 100
            local trend = math.floor(((nextPrice / base) - 1.0) * 100 + 0.5)
            local demand = trend >= 20 and 'sehr hoch' or trend >= 5 and 'hoch'
                or trend <= -20 and 'sehr niedrig' or trend <= -5 and 'niedrig' or 'normal'
            MySQL.update.await([[
                UPDATE rp_dynamic_prices
                SET current_price = ?, trend_percent = ?, demand_label = ?, updated_at = NOW()
                WHERE item_key = ?]], { nextPrice, trend, demand, r.item_key })
        end
    end
    -- Preisalarme: Online-Spieler mit erreichtem Zielpreis informieren, einmalig
    local alarms = MySQL.query.await([[
        SELECT a.id, a.citizenid, a.item_key, a.target_price, p.current_price, i.label
        FROM rp_price_alarms a
        JOIN rp_dynamic_prices p ON p.item_key = a.item_key AND p.active = 1
        JOIN rp_items i ON i.item_key = a.item_key
        WHERE a.active = 1 AND a.notified_at IS NULL AND p.current_price <= a.target_price]]) or {}
    if #alarms == 0 then return end
    local online = {}
    for _, src in ipairs(GetPlayers()) do
        local c = cid(src)
        if c then online[c] = src end
    end
    for _, a in ipairs(alarms) do
        local src = online[a.citizenid]
        if src then
            notify(src, ('Preisalarm: %s kostet jetzt %s Euro (Ziel %s Euro).'):format(
                a.label, a.current_price, a.target_price), 'success')
            MySQL.update.await('UPDATE rp_price_alarms SET notified_at = NOW() WHERE id = ?', { a.id })
        end
    end
end

CreateThread(function()
    Wait(5000)
    broadcastState()
    while true do
        local minutes = math.max(5, math.floor(setting('city_dynamics_interval_minutes', 30)))
        Wait(minutes * 60000)
        if setting('city_dynamics_enabled', 1) >= 1 then
            rotateCity(false)
            updatePrices()
        end
    end
end)

AddEventHandler('playerJoining', function()
    local src = source
    CreateThread(function()
        Wait(8000)
        local state = currentState()
        if state then TriggerClientEvent('stadt_dynamik:apply', src, state) end
    end)
end)

RegisterCommand('stadtlage', function(src)
    local state = currentState()
    if not state then notify(src, 'Stadtlage noch nicht bereit.', 'error') return end
    if src == 0 then
        notify(src, ('Wetter %s, %s Grad, Verkehr %s'):format(state.label, state.temperature, state.traffic_label))
        return
    end
    TriggerClientEvent('stadt_dynamik:menu', src, { state = state })
end, false)

RegisterCommand('stadtwetter', function(src)
    local rows = MySQL.query.await([[
        SELECT f.slot_label, w.label, w.temperature, w.wind_kmh, w.rain_chance,
               (SELECT traffic_label FROM rp_city_state WHERE id = 1) AS traffic_label
        FROM rp_weather_forecast f
        JOIN rp_weather_types w ON w.weather_key = f.weather_key
        WHERE f.active = 1 ORDER BY f.sort_order]]) or {}
    if src == 0 then
        for _, r in ipairs(rows) do
            notify(src, ('%s: %s, %s Grad, Regen %s Prozent'):format(
                r.slot_label, r.label, r.temperature, r.rain_chance))
        end
        return
    end
    TriggerClientEvent('stadt_dynamik:forecast', src, rows)
end, false)

RegisterCommand('verkehrslage', function(src)
    local state = currentState()
    if not state then notify(src, 'Verkehrslage noch nicht bereit.', 'error') return end
    notify(src, ('Verkehr Eisenach/Gotha: %s. Wetter: %s, %s Grad.'):format(
        state.traffic_label, state.label, state.temperature))
end, false)

RegisterCommand('marktpreise', function(src)
    local rows = MySQL.query.await([[
        SELECT p.item_key, i.label, p.base_price, p.current_price,
               p.trend_percent, p.demand_label
        FROM rp_dynamic_prices p
        JOIN rp_items i ON i.item_key = p.item_key
        WHERE p.active = 1 ORDER BY p.trend_percent DESC, i.label]]) or {}
    if src == 0 then
        for _, r in ipairs(rows) do
            notify(src, ('%s: %s Euro (%s Prozent, Nachfrage %s)'):format(
                r.label, r.current_price, r.trend_percent, r.demand_label))
        end
        return
    end
    TriggerClientEvent('stadt_dynamik:prices', src, rows)
end, false)

RegisterCommand('preisalarm', function(src, args)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    local action = (args[1] or 'liste'):lower()
    if action == 'liste' then
        local rows = MySQL.query.await([[
            SELECT a.id, a.item_key, a.target_price, p.current_price, i.label
            FROM rp_price_alarms a
            JOIN rp_dynamic_prices p ON p.item_key = a.item_key
            JOIN rp_items i ON i.item_key = a.item_key
            WHERE a.citizenid = ? AND a.active = 1 ORDER BY a.created_at DESC LIMIT 30]], { c }) or {}
        TriggerClientEvent('stadt_dynamik:alarms', src, rows)
        return
    end
    if action == 'loeschen' then
        local id = tonumber(args[2])
        if not id then notify(src, '/preisalarm loeschen ID', 'error') return end
        local changed = MySQL.update.await(
            'UPDATE rp_price_alarms SET active = 0 WHERE id = ? AND citizenid = ? AND active = 1', { id, c })
        notify(src, changed and changed > 0 and 'Preisalarm geloescht.' or 'Preisalarm nicht gefunden.',
            changed and changed > 0 and 'success' or 'error')
        return
    end
    local itemKey = action
    local target = tonumber(args[2])
    if not target or target <= 0 or target > 100000 then
        notify(src, '/preisalarm ITEM_KEY ZIELPREIS, z. B. /preisalarm kaffee 3', 'error')
        return
    end
    local item = MySQL.single.await([[
        SELECT p.item_key, p.current_price, i.label FROM rp_dynamic_prices p
        JOIN rp_items i ON i.item_key = p.item_key
        WHERE p.item_key = ? AND p.active = 1]], { itemKey })
    if not item then
        notify(src, 'Dieses Item hat keinen dynamischen Preis. Liste: /marktpreise', 'error')
        return
    end
    local limit = math.max(1, math.floor(setting('price_alarm_limit', 10)))
    local count = tonumber(MySQL.scalar.await(
        'SELECT COUNT(*) FROM rp_price_alarms WHERE citizenid = ? AND active = 1', { c })) or 0
    if count >= limit then
        notify(src, ('Maximal %d aktive Preisalarme. Erst einen loeschen.'):format(limit), 'error')
        return
    end
    MySQL.insert.await(
        'INSERT INTO rp_price_alarms (citizenid, item_key, target_price) VALUES (?, ?, ?)',
        { c, itemKey, target })
    notify(src, ('Preisalarm gesetzt: %s bis %s Euro (aktuell %s Euro).'):format(
        item.label, target, item.current_price), 'success')
end, false)

RegisterCommand('wetterwechsel', function(src)
    if src ~= 0 and not IsPlayerAceAllowed(src, 'eisenach.admin') then
        notify(src, 'Nur Admin+.', 'error') return
    end
    local state = rotateCity(true)
    if not state then notify(src, 'Wetterwechsel fehlgeschlagen.', 'error') return end
    notify(src, ('Neues Wetter: %s, %s Grad, Verkehr %s.'):format(
        state.label, state.temperature, state.traffic_label), 'success')
end, false)

RegisterCommand('stadtupdate', function(src)
    if src ~= 0 and not IsPlayerAceAllowed(src, 'eisenach.admin') then
        notify(src, 'Nur Admin+.', 'error') return
    end
    rotateCity(true)
    updatePrices()
    notify(src, 'Stadtlage und Marktpreise aktualisiert.', 'success')
end, false)
