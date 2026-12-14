-- Eisenach RP v20 Unwetter/Katastrophen Client: Wetter-Effekte, Sirene,
-- Handy-Warnung, Menues dunkelblau-schwarz/orange (ox_lib).
local active = nil

local function context(id, title, options)
    lib.registerContext({ id = id, title = title, options = options })
    lib.showContext(id)
end
local function run(cmd)
    return function() ExecuteCommand(cmd) end
end

local function applyEffects(ev)
    active = ev
    if not ev then
        SetArtificialLightsState(false)
        SetWindSpeed(5.0)
        SetRainLevel(0.0)
        return
    end
    if ev.gta_weather and ev.gta_weather ~= '' then
        SetWeatherTypeOverTime(ev.gta_weather, 20.0)
        SetWeatherTypeNowPersist(ev.gta_weather)
    end
    SetWindSpeed(tonumber(ev.wind_speed) or 10.0)
    SetRainLevel(tonumber(ev.rain_level) or 0.0)
    SetArtificialLightsState(tonumber(ev.blackout) == 1)
    if tonumber(ev.warn_level) and tonumber(ev.warn_level) >= 4 then
        ShakeGameplayCam('SMALL_EXPLOSION_SHAKE', 0.15)
    end
end

RegisterNetEvent('unwetter:apply', function(ev) applyEffects(ev) end)

RegisterNetEvent('unwetter:warning', function(data)
    data = data or {}
    -- Sirenen-/Warnton + Handy-Warnung als grosse Benachrichtigung
    PlaySoundFrontend(-1, 'CHECKPOINT_MISSED', 'HUD_MINI_GAME_SOUNDSET', true)
    Wait(600)
    PlaySoundFrontend(-1, 'CHECKPOINT_MISSED', 'HUD_MINI_GAME_SOUNDSET', true)
    lib.notify({
        title = ('WARNSTUFE %s: %s'):format(data.warn_level or '?', data.label or 'Unwetter'),
        description = data.message or 'Bitte Anweisungen der Einsatzkraefte beachten.',
        type = 'error', duration = 15000, position = 'top',
    })
    if data.event then applyEffects(data.event) end
end)

RegisterNetEvent('unwetter:menu', function(data)
    data = data or {}
    local ev = data.event
    local options = {}
    if ev then
        options[#options + 1] = {
            title = ('AKTIV: %s (Warnstufe %s)'):format(ev.label or '?', ev.warn_level or '?'),
            description = ('Gebiet %s | %s'):format(ev.area or '-', ev.advice or ''),
            icon = 'fa-solid fa-triangle-exclamation',
        }
    else
        options[#options + 1] = {
            title = 'Keine aktive Katastrophe',
            description = 'Aktuelle Warnlage ansehen',
            icon = 'fa-solid fa-circle-check', onSelect = run('warnstufe'),
        }
    end
    options[#options + 1] = { title = 'Warnlage / Warnstufen', description = 'Alle Stufen 1 bis 5 erklaert',
        icon = 'fa-solid fa-tower-broadcast', onSelect = run('warnstufe') }
    options[#options + 1] = { title = 'Strassensperren', description = 'Gesperrte Strassen und Gebiete',
        icon = 'fa-solid fa-road-barrier', onSelect = run('sperren') }
    options[#options + 1] = { title = 'Evakuierung', description = 'Zum Sammelpunkt bringen lassen',
        icon = 'fa-solid fa-person-running', onSelect = run('evakuieren') }
    options[#options + 1] = { title = 'Schaden melden', description = 'Schaeden an Gebaeuden/Strassen melden',
        icon = 'fa-solid fa-house-crack', onSelect = run('schadenmelden') }
    options[#options + 1] = { title = 'Notruf 112', description = 'Feuerwehr/Rettung ueber Handy',
        icon = 'fa-solid fa-phone', onSelect = run('112') }
    options[#options + 1] = { title = 'Hauptmenue (F1)', description = 'Alle Funktionen mit Suche und Favoriten',
        icon = 'fa-solid fa-bars', onSelect = run('menues') }
    context('eisenach_unwetter', 'Unwetter/Katastrophen Eisenach RP', options)
end)

RegisterNetEvent('unwetter:levels', function(rows)
    local options = {}
    for _, r in ipairs(rows or {}) do
        options[#options + 1] = {
            title = ('Warnstufe %s: %s'):format(r.warn_level or '?', r.label or ''),
            description = r.advice or '',
            icon = 'fa-solid fa-triangle-exclamation',
        }
    end
    if #options == 0 then
        options[1] = { title = 'Keine Warnstufen', description = 'Bitte spaeter erneut versuchen.',
            icon = 'fa-solid fa-cloud' }
    end
    context('eisenach_warnstufen', 'Warnstufen Eisenach RP', options)
end)

RegisterNetEvent('unwetter:zones', function(rows)
    local options = {}
    for _, r in ipairs(rows or {}) do
        options[#options + 1] = {
            title = ('%s (%s)'):format(r.label or '?', r.area or '-'),
            description = ('Art: %s | Radius %s m'):format(r.kind or '-', r.radius or '-'),
            icon = r.kind == 'sperre' and 'fa-solid fa-road-barrier' or 'fa-solid fa-location-dot',
        }
    end
    if #options == 0 then
        options[1] = { title = 'Keine Sperren aktiv', description = 'Alle Strassen frei.',
            icon = 'fa-solid fa-road' }
    end
    context('eisenach_sperren', 'Strassensperren und Zonen', options)
end)

RegisterNetEvent('unwetter:evacuate', function(point)
    if not point then return end
    local ped = PlayerPedId()
    SetEntityCoords(ped, tonumber(point.x) or 0.0, tonumber(point.y) or 0.0,
        tonumber(point.z) or 0.0, false, false, false, false)
    lib.notify({ title = 'Evakuierung', description = ('Du bist am Sammelpunkt: %s'):format(point.label or ''),
        type = 'success', duration = 8000 })
end)
