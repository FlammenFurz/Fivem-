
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

local callUiState = nil
RegisterNetEvent('eisenach_behoerden:ring', function(fromName, number, callId)
    callUiState = 'ringing'
    lib.showTextUI('[Handy] Eingehender Anruf ' .. number .. ' von ' .. fromName .. '  |  /annehmen  /ablehnen')
    notify('Eingehender Anruf (' .. number .. ') von ' .. fromName .. ' - /annehmen oder /ablehnen', 'warning')
    CreateThread(function()
        while callUiState == 'ringing' do
            PlaySoundFrontend(-1, 'PHONE_RING', 'Phone_SoundSet_Default', true)
            Wait(3000)
        end
    end)
end)
RegisterNetEvent('eisenach_behoerden:callState', function(msg, state)
    notify(msg)
    if state == 'connected' then
        callUiState = 'connected'
        lib.showTextUI('[Handy] Verbunden - Voice-Chat aktiv  |  /auflegen')
    elseif state == 'ended' then
        callUiState = nil
        lib.hideTextUI()
    end
end)
RegisterNetEvent('eisenach_behoerden:waypoint', function(x, y) SetNewWaypoint(x, y) notify('Wegpunkt zum Einsatz gesetzt.') end)
