-- Eisenach RP v19 Stadt-Dynamik Client: Wetter/Verkehr anwenden,
-- Menues dunkelblau-schwarz/orange (ox_lib).
local traffic = { vehicle = 0.8, ped = 0.8 }

local function context(id, title, options)
    lib.registerContext({ id = id, title = title, options = options })
    lib.showContext(id)
end
local function run(cmd)
    return function() ExecuteCommand(cmd) end
end

RegisterNetEvent('stadt_dynamik:apply', function(state)
    state = state or {}
    if state.weather and state.weather ~= '' then
        SetWeatherTypeOverTime(state.weather, 30.0)
        SetWeatherTypeNowPersist(state.weather)
    end
    traffic.vehicle = tonumber(state.traffic_vehicle) or traffic.vehicle
    traffic.ped = tonumber(state.traffic_ped) or traffic.ped
end)

CreateThread(function()
    while true do
        SetVehicleDensityMultiplierThisFrame(traffic.vehicle)
        SetRandomVehicleDensityMultiplierThisFrame(traffic.vehicle)
        SetParkedVehicleDensityMultiplierThisFrame(traffic.vehicle)
        SetPedDensityMultiplierThisFrame(traffic.ped)
        SetScenarioPedDensityMultiplierThisFrame(traffic.ped, traffic.ped)
        Wait(0)
    end
end)

RegisterNetEvent('stadt_dynamik:menu', function(data)
    data = data or {}
    local s = data.state or {}
    context('eisenach_stadtlage', 'Stadtlage Eisenach RP', {
        { title = ('Wetter: %s (%s Grad)'):format(s.label or '-', s.temperature or '-'),
          description = 'Vorhersage und naechster Wechsel ansehen',
          icon = 'fa-solid fa-cloud-sun', onSelect = run('stadtwetter') },
        { title = ('Verkehr: %s'):format(s.traffic_label or '-'),
          description = 'Verkehrslage Eisenach und Gotha',
          icon = 'fa-solid fa-car', onSelect = run('verkehrslage') },
        { title = 'Dynamische Marktpreise',
          description = 'Preise steigen und fallen je nach Nachfrage',
          icon = 'fa-solid fa-chart-line', onSelect = run('marktpreise') },
        { title = 'Meine Preisalarme',
          description = 'Alarm, wenn ein Item guenstig wird',
          icon = 'fa-solid fa-bell', onSelect = run('preisalarm liste') },
        { title = 'Hauptmenue (F1)', description = 'Alle Funktionen mit Suche und Favoriten',
          icon = 'fa-solid fa-bars', onSelect = run('menues') },
    })
end)

RegisterNetEvent('stadt_dynamik:forecast', function(rows)
    local options = {}
    for _, r in ipairs(rows or {}) do
        options[#options + 1] = {
            title = ('%s: %s (%s Grad)'):format(r.slot_label or '', r.label or '', r.temperature or '-'),
            description = ('Wind %s km/h, Regen %s Prozent, Verkehr %s'):format(
                r.wind_kmh or '-', r.rain_chance or '-', r.traffic_label or '-'),
            icon = 'fa-solid fa-cloud-sun',
        }
    end
    if #options == 0 then
        options[1] = { title = 'Keine Vorhersage', description = 'Bitte spaeter erneut versuchen.', icon = 'fa-solid fa-cloud' }
    end
    context('eisenach_wettervorhersage', 'Wetter Eisenach und Gotha', options)
end)

RegisterNetEvent('stadt_dynamik:prices', function(rows)
    local options = {}
    for _, r in ipairs(rows or {}) do
        local trend = tonumber(r.trend_percent) or 0
        options[#options + 1] = {
            title = ('%s: %s Euro (%s%s Prozent)'):format(
                r.label or r.item_key or '', r.current_price or '-', trend >= 0 and '+' or '', trend),
            description = ('Basis %s Euro, Nachfrage %s | Preisalarm: /preisalarm %s ZIELPREIS'):format(
                r.base_price or '-', r.demand_label or '-', r.item_key or ''),
            icon = trend >= 0 and 'fa-solid fa-arrow-trend-up' or 'fa-solid fa-arrow-trend-down',
        }
    end
    if #options == 0 then
        options[1] = { title = 'Keine Preise', description = 'Bitte spaeter erneut versuchen.', icon = 'fa-solid fa-chart-line' }
    end
    context('eisenach_marktpreise', 'Dynamische Marktpreise', options)
end)

RegisterNetEvent('stadt_dynamik:alarms', function(rows)
    local options = {}
    for _, r in ipairs(rows or {}) do
        options[#options + 1] = {
            title = ('%s bis %s Euro'):format(r.label or r.item_key or '', r.target_price or '-'),
            description = ('Aktuell %s Euro | Loeschen: /preisalarm loeschen %s'):format(
                r.current_price or '-', r.id or ''),
            icon = 'fa-solid fa-bell',
        }
    end
    if #options == 0 then
        options[1] = { title = 'Keine Preisalarme',
            description = 'Setzen mit /preisalarm ITEM_KEY ZIELPREIS, z. B. /preisalarm kaffee 3',
            icon = 'fa-solid fa-bell-slash' }
    end
    context('eisenach_preisalarme', 'Meine Preisalarme', options)
end)
