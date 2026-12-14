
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
    Config = exports.eisenach_db:GetClientConfig('eisenach_housing')
    for _, m in ipairs(Config.Maklers or { Config.Makler }) do
        blip(m.x, m.y, m.z, 374, 2, m.name or 'Immobilien')
        point(m.x, m.y, m.z, m.name or 'Immobilien', function()
            ExecuteCommand('haeuserliste ' .. (m.city or ''))
        end)
    end
end)
RegisterNetEvent('eisenach_housing:list', function(rows)
    local options = {}
    for _, h in ipairs(rows) do
        local status = h.owner_citizenid and 'VERKAUFT' or 'FREI'
        options[#options + 1] = { title = h.address,
            description = ('%s (%s) | %d Zimmer | %s | %s'):format(h.district, h.city_key or 'eisenach', h.rooms, string.format('%.0f Euro', h.price), status),
            onSelect = function()
                SetNewWaypoint(h.x, h.y)
                if not h.owner_citizenid then TriggerServerEvent('eisenach_housing:buy', h.id) end
            end }
    end
    lib.registerContext({ id = 'haeuser', title = 'Haeuser Eisenach & Gotha (alle kaufbar)', options = options })
    lib.showContext('haeuser')
end)

-- Moebel im generischen Innenraum anzeigen (Daten kommen serverseitig aus SQL)
local furnitureObjects = {}
local function clearFurniture()
    for _, object in ipairs(furnitureObjects) do
        if DoesEntityExist(object) then DeleteObject(object) end
    end
    furnitureObjects = {}
end
RegisterNetEvent('eisenach_housing:furniture', function(rows)
    clearFurniture()
    CreateThread(function()
        for _, row in ipairs(rows or {}) do
            local model = GetHashKey(row.model)
            RequestModel(model)
            local timeout = 0
            while not HasModelLoaded(model) and timeout < 100 do Wait(10); timeout = timeout + 1 end
            if HasModelLoaded(model) then
                local slot = tonumber(row.slot) or 1
                local column = (slot - 1) % 6
                local line = math.floor((slot - 1) / 6)
                local object = CreateObject(model,
                    Config.Interior.x - 4.0 + column * 1.6,
                    Config.Interior.y + 2.0 + line * 1.6,
                    Config.Interior.z,
                    false, false, false)
                if object ~= 0 then
                    SetEntityHeading(object, 180.0)
                    FreezeEntityPosition(object, true)
                    furnitureObjects[#furnitureObjects + 1] = object
                end
                SetModelAsNoLongerNeeded(model)
            end
        end
    end)
end)
AddEventHandler('onResourceStop', function(resource)
    if resource == GetCurrentResourceName() then clearFurniture() end
end)
