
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
    Config = exports.eisenach_db:GetClientConfig('eisenach_wirtschaft')
    blip(Config.Restaurant.x, Config.Restaurant.y, Config.Restaurant.z, 93, 2, 'Restaurant Eisenach')
    point(Config.Restaurant.x, Config.Restaurant.y, Config.Restaurant.z, 'Restaurant Eisenach', function() ExecuteCommand('speisekarte') end)
    if Config.ChristmasMarket.enabled then
        blip(Config.ChristmasMarket.x, Config.ChristmasMarket.y, Config.ChristmasMarket.z, 486, 1, 'Weihnachtsmarkt Eisenach')
        point(Config.ChristmasMarket.x, Config.ChristmasMarket.y, Config.ChristmasMarket.z, 'Weihnachtsmarkt', function() ExecuteCommand('weihnachtsmarkt') end)
    end
    blip(Config.PetShop.x, Config.PetShop.y, Config.PetShop.z, 141, 6, 'Tierheim Eisenach')
    point(Config.PetShop.x, Config.PetShop.y, Config.PetShop.z, 'Tierheim Eisenach', function() ExecuteCommand('haustier') end)
end)
