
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
    Config = exports.eisenach_db:GetClientConfig('eisenach_player')
    for _, b in ipairs(Config.Banks) do
        blip(b.x, b.y, b.z, 108, 2, b.name)
        point(b.x, b.y, b.z, b.name, function() ExecuteCommand('bankmenu') end)
    end
    for _, s in ipairs(Config.Shops) do
        blip(s.x, s.y, s.z, 52, 2, s.name)
        point(s.x, s.y, s.z, s.name, function() TriggerServerEvent('eisenach_player:shop', s.id) end)
    end
    local d = Config.DrivingSchool
    point(d.x, d.y, d.z, 'Fahrschule Eisenach', function() ExecuteCommand('fahrschule') end)
    point(Config.Tuev.x, Config.Tuev.y, Config.Tuev.z, 'TÜV Eisenach', function() ExecuteCommand('tuev') end)
    for _, c in ipairs(Config.Clothing) do
        blip(c.x, c.y, c.z, 73, 6, c.name)
        point(c.x, c.y, c.z, c.name, function() ExecuteCommand('kleidung') end)
    end
end)
RegisterNetEvent('eisenach_player:shopMenu', function(shopId, items)
    local options = {}
    for _, it in ipairs(items) do
        options[#options + 1] = { title = it.label, description = string.format('%.2f Euro, Bestand %d', it.price, it.stock),
            onSelect = function() TriggerServerEvent('eisenach_player:buy', shopId, it.item) end }
    end
    lib.registerContext({ id = 'shop', title = 'Shop', options = options })
    lib.showContext('shop')
end)
