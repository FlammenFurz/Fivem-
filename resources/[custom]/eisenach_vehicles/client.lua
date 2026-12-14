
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
    for _, d in ipairs(Config.Dealers or { Config.Dealer }) do
        blip(d.x, d.y, d.z, 225, 2, d.name or 'Autohaus')
        point(d.x, d.y, d.z, d.name or 'Autohaus', function() ExecuteCommand('autohaus') end)
    end
    for _, w in ipairs(Config.Workshops or {}) do
        if w.category == 'workshop' then
            blip(w.x, w.y, w.z, 446, 5, w.name or 'Werkstatt')
            point(w.x, w.y, w.z, (w.name or 'Werkstatt') .. ': /werkstatt KENNZEICHEN', function()
                notify('Reparatur: /werkstatt KENNZEICHEN eingeben.')
            end)
        end
    end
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
    lib.registerContext({ id = 'autohaus', title = 'Autohaus Eisenach/Gotha', options = options })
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


-- Fahrzeug-Menue: eigene Fahrzeuge, Spitzname, Garagenwechsel, Historie
RegisterNetEvent('eisenach_vehicles:waypoint', function(x, y) SetNewWaypoint(x, y) end)
RegisterNetEvent('eisenach_vehicles:deleteCurrent', function(plate)
    local veh = GetVehiclePedIsIn(PlayerPedId(), false)
    if veh ~= 0 and GetVehicleNumberPlateText(veh):gsub('%s+', '') == plate then
        TaskLeaveVehicle(PlayerPedId(), veh, 0)
        Wait(800)
        DeleteVehicle(veh)
    end
end)
RegisterNetEvent('eisenach_vehicles:repairCurrent', function(plate)
    local veh = GetVehiclePedIsIn(PlayerPedId(), false)
    if veh ~= 0 and GetVehicleNumberPlateText(veh):gsub('%s+', '') == plate then
        SetVehicleFixed(veh)
        SetVehicleDeformationFixed(veh)
    end
end)
RegisterNetEvent('eisenach_vehicles:myVehicles', function(rows, garages, transferFee, repairPrice)
    local options = {}
    for _, v in ipairs(rows) do
        local title = (v.nickname and v.nickname ~= '' and (v.nickname .. ' - ') or '')
            .. (v.label or v.model) .. ' [' .. v.plate .. ']'
        options[#options + 1] = {
            title = title,
            description = 'Status ' .. v.state .. ' | Garage ' .. v.garage .. ' | Tank '
                .. math.floor(v.fuel or 0) .. '%',
            onSelect = function()
                local sub = {
                    { title = 'Spitzname geben', onSelect = function()
                        local input = lib.inputDialog('Spitzname', {
                            { type = 'input', label = 'Name fuer ' .. v.plate, required = true, max = 64 },
                        })
                        if input and input[1] then
                            TriggerServerEvent('eisenach_vehicles:rename', v.id, input[1])
                        end
                    end },
                    { title = 'Service-Historie', onSelect = function()
                        TriggerServerEvent('eisenach_vehicles:serviceHistory', v.id)
                    end },
                    { title = 'Werkstatt: /werkstatt ' .. v.plate,
                      description = 'Reparatur ' .. string.format('%.0f Euro', repairPrice) .. ' an der Werkstatt' },
                }
                for _, g in ipairs(garages) do
                    if g.id ~= v.garage then
                        sub[#sub + 1] = {
                            title = 'Garage wechseln: ' .. g.name,
                            description = string.format('%.0f Euro', transferFee) .. ' Gebuehr, nur eingeparkt',
                            onSelect = function()
                                TriggerServerEvent('eisenach_vehicles:transferGarage', v.id, g.id)
                            end,
                        }
                    end
                end
                lib.registerContext({ id = 'fahrzeug_detail', title = title, options = sub })
                lib.showContext('fahrzeug_detail')
            end,
        }
    end
    if #options == 0 then options[1] = { title = 'Keine eigenen Fahrzeuge', description = 'Autohaus Eisenach besuchen' } end
    lib.registerContext({ id = 'meine_fahrzeuge', title = 'Meine Fahrzeuge', options = options })
    lib.showContext('meine_fahrzeuge')
end)
RegisterNetEvent('eisenach_vehicles:history', function(veh, rows)
    local options = {}
    for _, r in ipairs(rows) do
        options[#options + 1] = {
            title = r.service .. ' - ' .. tostring(r.created_at),
            description = (r.detail or '') .. ' | ' .. string.format('%.0f Euro', tonumber(r.cost) or 0),
        }
    end
    if #options == 0 then options[1] = { title = 'Noch keine Eintraege' } end
    lib.registerContext({ id = 'fahrzeug_historie', title = 'Historie ' .. veh.plate, options = options })
    lib.showContext('fahrzeug_historie')
end)
