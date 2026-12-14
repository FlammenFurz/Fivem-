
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
RegisterKeyMapping('hud', 'HUD ein/aus', 'keyboard', 'F9')
RegisterCommand('regeln', function()
    lib.alertDialog({ header = 'Regeln Eisenach RP', content = '1. Realistisches Roleplay, kein RDM/VDM.\n2. Kein Fail-RP, keine Beleidigungen.\n3. Notruf-Missbrauch wird bestraft.\n4. Admin-Anweisungen folgen.\n5. Viel Spass in Eisenach!', centered = true })
end, false)
RegisterCommand('hilfe', function()
    lib.registerContext({ id = 'hilfe', title = 'Hilfe - Eisenach RP', options = {
        { title = 'Geld & Bank', description = '/konto /einzahlen /abheben /ueberweisen', icon = 'landmark' },
        { title = 'Handy', description = '/handy /apps /sms /anrufen', icon = 'mobile' },
        { title = 'Jobs', description = '/dienst /jobhilfe /skills /zweitjob', icon = 'briefcase' },
        { title = 'Fahrzeuge & Haeuser', description = '/autohaus /garage /haeuserliste /haus', icon = 'house' },
        { title = 'Notruf', description = '/110 Polizei, /112 Rettung/Feuerwehr', icon = 'phone' },
        { title = 'Support', description = '/report fuer Hilfe vom Team', icon = 'headset' },
        { title = 'Regeln', description = '/regeln', icon = 'book', onSelect = function() ExecuteCommand('regeln') end },
    }})
    lib.showContext('hilfe')
end, false)
