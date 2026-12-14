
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

CreateThread(function()
    while not exports.eisenach_db:IsClientReady() do Wait(100) end
    Config = exports.eisenach_db:GetClientConfig('eisenach_jobs')
    blip(Config.JobCenter.x, Config.JobCenter.y, Config.JobCenter.z, 351, 2, 'Arbeitsagentur Eisenach')
    point(Config.JobCenter.x, Config.JobCenter.y, Config.JobCenter.z, 'Arbeitsagentur', function() ExecuteCommand('arbeitsagentur') end)
end)
RegisterNetEvent('eisenach_jobs:menu', function(jobs)
    local options = {}
    for _, j in ipairs(jobs) do
        options[#options + 1] = { title = j.label, description = 'Ziviler Job - sofort anfangen',
            onSelect = function() TriggerServerEvent('eisenach_jobs:take', j.name) end }
    end
    lib.registerContext({ id = 'jobs', title = 'Arbeitsagentur Eisenach', options = options })
    lib.showContext('jobs')
end)

RegisterNetEvent('eisenach_jobs:heal', function() SetEntityHealth(PlayerPedId(), 200) notify('Du wurdest behandelt.', 'success') end)
