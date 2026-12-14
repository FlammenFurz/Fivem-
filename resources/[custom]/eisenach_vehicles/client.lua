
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
    Config = exports.eisenach_db:GetClientConfig('eisenach_vehicles')
    blip(Config.Dealer.x, Config.Dealer.y, Config.Dealer.z, 225, 2, 'Autohaus Eisenach')
    point(Config.Dealer.x, Config.Dealer.y, Config.Dealer.z, 'Autohaus Eisenach', function() ExecuteCommand('autohaus') end)
    for _, g in ipairs(Config.Garages) do
        blip(g.x, g.y, g.z, 357, 5, g.name)
        point(g.x, g.y, g.z, g.name, function() TriggerServerEvent('eisenach_vehicles:garage', g.id) end)
    end
    blip(Config.Impound.x, Config.Impound.y, Config.Impound.z, 68, 1, 'Abschlepphof Eisenach')
    point(Config.Impound.x, Config.Impound.y, Config.Impound.z, 'Abschlepphof', function() ExecuteCommand('abschlepphof') end)
end)
RegisterNetEvent('eisenach_vehicles:catalog', function(rows)
    local options = {}
    for _, v in ipairs(rows) do
        options[#options + 1] = { title = v.label, description = v.category .. ' - ' .. string.format('%.0f Euro', v.price),
            onSelect = function() TriggerServerEvent('eisenach_vehicles:buy', v.model) end }
    end
    lib.registerContext({ id = 'autohaus', title = 'Autohaus Eisenach', options = options })
    lib.showContext('autohaus')
end)
RegisterNetEvent('eisenach_vehicles:garageMenu', function(garageId, rows)
    local options = {}
    for _, v in ipairs(rows) do
        options[#options + 1] = { title = v.model .. ' [' .. v.plate .. ']',
            description = 'Tank ' .. math.floor(v.fuel) .. '% - ausparken',
            onSelect = function() TriggerServerEvent('eisenach_vehicles:spawn', v.id, garageId) end }
    end
    if #options == 0 then options[1] = { title = 'Keine Fahrzeuge hier' } end
    lib.registerContext({ id = 'garage', title = 'Garage', options = options })
    lib.showContext('garage')
end)
RegisterNetEvent('eisenach_vehicles:spawnClient', function(model, plate, fuel, x, y, z)
    local hash = GetHashKey(model)
    RequestModel(hash)
    local t = 0
    while not HasModelLoaded(hash) and t < 100 do Wait(50); t = t + 1 end
    local veh = CreateVehicle(hash, x, y, z, 0.0, true, false)
    SetVehicleNumberPlateText(veh, plate)
    SetVehicleFuelLevel(veh, fuel + 0.0)
    SetPedIntoVehicle(PlayerPedId(), veh, -1)
    notify('Fahrzeug ausgeparkt: ' .. plate, 'success')
end)
RegisterCommand('motor', function()
    local veh = GetVehiclePedIsIn(PlayerPedId(), false)
    if veh ~= 0 then SetVehicleEngineOn(veh, not GetIsVehicleEngineRunning(veh), false, true) end
end, false)
-- Verbrauch: alle 30s im fahrenden Auto Tank an Server melden
CreateThread(function()
    while true do
        Wait(30000)
        local veh = GetVehiclePedIsIn(PlayerPedId(), false)
        if veh ~= 0 and GetPedInVehicleSeat(veh, -1) == PlayerPedId() and GetEntitySpeed(veh) > 2.0 then
            local fuel = math.max(0.0, GetVehicleFuelLevel(veh) - 0.6)
            SetVehicleFuelLevel(veh, fuel)
            TriggerServerEvent('eisenach_vehicles:fuel', GetVehicleNumberPlateText(veh), fuel)
            if fuel < 10.0 then notify('Tank fast leer! Tankstelle aufsuchen (/tanken).', 'warning') end
        end
    end
end)
