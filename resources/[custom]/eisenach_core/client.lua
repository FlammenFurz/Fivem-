
-- Gemeinsame Client-Hilfen
local function notify(msg, typ)
    lib.notify({ title = 'Eisenach RP', description = msg, type = typ or 'inform' })
end
local function blip(x, y, z, sprite, color, name, scale)
    local b = AddBlipForCoord(x, y, z)
    SetBlipSprite(b, sprite); SetBlipColour(b, color); SetBlipScale(b, scale or 0.8)
    SetBlipAsShortRange(b, true)
    BeginTextCommandSetBlipName('STRING'); AddTextComponentString(name); EndTextCommandSetBlipName(b)
    return b
end
-- Interaktionspunkt mit [E]
local function point(x, y, z, label, onUse, dist)
    CreateThread(function()
        local shown = false
        while true do
            local sleep = 800
            local c = GetEntityCoords(PlayerPedId())
            local d = #(c - vector3(x, y, z))
            if d < (dist or 25.0) then
                sleep = 0
                DrawMarker(2, x, y, z + 0.4, 0.0, 0.0, 0.0, 0.0, 180.0, 0.0, 0.35, 0.35, 0.35, 46, 160, 67, 180, false, true, 2, false, nil, nil, false)
                if d < 2.2 then
                    if not shown then lib.showTextUI('[E] ' .. label); shown = true end
                    if IsControlJustReleased(0, 38) then onUse() end
                elseif shown then lib.hideTextUI(); shown = false end
            elseif shown then lib.hideTextUI(); shown = false end
            Wait(sleep)
        end
    end)
end

-- HUD + Orte + Hilfe
local hudOn = true
CreateThread(function()
    while not exports.eisenach_db:IsClientReady() do Wait(100) end
    Config = exports.eisenach_db:GetClientConfig('eisenach_core')
    for _, p in ipairs(Config.Places) do blip(p.x, p.y, p.z, p.sprite, p.color, p.name) end
end)
RegisterNetEvent('eisenach_core:hud', function(data)
    if hudOn then SendNUIMessage({ action = 'hud', data = data }) end
end)
RegisterCommand('hud', function()
    hudOn = not hudOn
    SendNUIMessage({ action = hudOn and 'show' or 'hide' })
    notify(hudOn and 'HUD eingeblendet.' or 'HUD ausgeblendet.')
end, false)
CreateThread(function()
    while not Config or not Config.Keys do Wait(100) end
    RegisterKeyMapping('hud', 'HUD ein/aus', 'keyboard', Config.Keys.hud or 'F9')
end)
RegisterCommand('regeln', function()
    local r = (Config.Texts and Config.Texts.regeln) or { title = 'Regeln', body = 'Regeln stehen in der Datenbank (rp_texts).' }
    lib.alertDialog({ header = r.title, content = r.body, centered = true })
end, false)
RegisterCommand('hilfe', function()
    local options = {}
    local order = { 'hilfe_staedte', 'hilfe_gotha', 'hilfe_geld', 'hilfe_handy', 'hilfe_jobs', 'hilfe_fraktionen', 'hilfe_jobcenter', 'hilfe_charakter', 'hilfe_sim', 'hilfe_bezahlen', 'hilfe_schulden', 'hilfe_fahrzeuge', 'hilfe_notruf', 'hilfe_items', 'hilfe_support' }
    for _, key in ipairs(order) do
        local tx = Config.Texts and Config.Texts[key]
        if tx then options[#options + 1] = { title = tx.title, description = tx.body } end
    end
    options[#options + 1] = { title = 'Regeln', description = '/regeln', icon = 'book', iconColor = '#c9a227', onSelect = function() ExecuteCommand('regeln') end }
    lib.registerContext({ id = 'hilfe', title = 'Hilfe - Eisenach RP', options = options })
    lib.showContext('hilfe')
end, false)


-- v5: Stadt-Menue Eisenach + Gotha (Orte/Linien aus SQL, Wegpunkte + Fahrt)
RegisterNetEvent('eisenach_core:waypoint', function(x, y, label)
    SetNewWaypoint(x, y)
    notify('Wegpunkt: ' .. (label or 'Ziel'))
end)
RegisterNetEvent('eisenach_core:cityMenu', function(data)
    local cityName = {}
    for _, c in ipairs(data.cities or {}) do cityName[c.key] = c.name end
    local options = {}
    options[#options + 1] = {
        title = 'Du bist in/bei: ' .. (data.currentCityName or 'Region Eisenach/Gotha'),
        description = 'Eisenach ist Hauptstadt, Gotha die zweite Stadt. Ort antippen = Wegpunkt.',
    }
    for _, c in ipairs(data.cities or {}) do
        if not data.onlyCity or data.onlyCity == c.key then
            options[#options + 1] = {
                title = c.name .. (c.isCapital and ' (Hauptstadt)' or ' (zweite Stadt)'),
                description = c.description,
                onSelect = function() SetNewWaypoint(c.x, c.y) notify('Wegpunkt: ' .. c.name .. ' Zentrum') end,
            }
        end
    end
    for _, place in ipairs(data.places or {}) do
        local c = GetEntityCoords(PlayerPedId())
        local dist = math.floor(#(c - vector3(place.x, place.y, place.z)))
        options[#options + 1] = {
            title = place.name,
            description = (cityName[place.city] or place.city) .. ' | ' .. dist .. ' m | Wegpunkt setzen',
            onSelect = function() SetNewWaypoint(place.x, place.y) notify('Wegpunkt: ' .. place.name) end,
        }
    end
    options[#options + 1] = { title = 'Verbindung Eisenach <-> Gotha (Bus/Taxi/Strassenbahn)' }
    for _, r in ipairs(data.routes or {}) do
        options[#options + 1] = {
            title = r.label,
            description = string.format('%.0f Euro | ca. %d Sek. | Abfahrt: %s (dort stehen, dann antippen)',
                r.price, r.duration, r.from.name),
            onSelect = function() TriggerServerEvent('eisenach_core:travel', r.key) end,
        }
    end
    lib.registerContext({ id = 'stadt_menu',
        title = data.onlyCity == 'gotha' and 'Gotha - Orte & Verbindung' or 'Staedte: Eisenach & Gotha',
        options = options })
    lib.showContext('stadt_menu')
end)
