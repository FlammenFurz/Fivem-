-- Eisenach RP v14 Polizei Plus Client: Handschellen, Verfolgungs-Blip, Panik-Marker.
-- 100% Selfmade, Daten kommen serverseitig aus SQL.
local cuffed = false
local pursuitBlip = nil

RegisterNetEvent('polizei_plus:cuff', function(state)
    cuffed = state == true
    local ped = PlayerPedId()
    if cuffed then
        RequestAnimDict('mp_arresting')
        while not HasAnimDictLoaded('mp_arresting') do Wait(50) end
        TaskPlayAnim(ped, 'mp_arresting', 'idle', 8.0, -8, -1, 49, 0, false, false, false)
        SetEnableHandcuffs(ped, true)
        DisablePlayerFiring(PlayerId(), true)
    else
        ClearPedTasks(ped)
        SetEnableHandcuffs(ped, false)
        DisablePlayerFiring(PlayerId(), false)
    end
end)

CreateThread(function()
    while true do
        if cuffed then
            DisableControlAction(0, 24, true)  -- Angriff
            DisableControlAction(0, 25, true)  -- Zielen
            DisableControlAction(0, 37, true)  -- Waffenrad
            DisableControlAction(0, 140, true) -- Nahkampf
            DisableControlAction(0, 141, true)
            DisableControlAction(0, 142, true)
            Wait(0)
        else
            Wait(500)
        end
    end
end)

RegisterNetEvent('polizei_plus:pursuitBlip', function(x, y, label)
    if pursuitBlip then RemoveBlip(pursuitBlip) end
    pursuitBlip = AddBlipForCoord(x + 0.0, y + 0.0, 0.0)
    SetBlipSprite(pursuitBlip, 161)
    SetBlipColour(pursuitBlip, 1)
    SetBlipScale(pursuitBlip, 1.1)
    SetBlipFlashes(pursuitBlip, true)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentString(label or 'Verfolgung')
    EndTextCommandSetBlipName(pursuitBlip)
    SetTimeout(60000, function()
        if pursuitBlip then RemoveBlip(pursuitBlip); pursuitBlip = nil end
    end)
end)

RegisterNetEvent('polizei_plus:waypoint', function(x, y)
    SetNewWaypoint(x + 0.0, y + 0.0)
end)
