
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
    blip(Config.Makler.x, Config.Makler.y, Config.Makler.z, 374, 2, 'Immobilien Eisenach')
    point(Config.Makler.x, Config.Makler.y, Config.Makler.z, 'Immobilien Eisenach', function() ExecuteCommand('haeuserliste') end)
end)
RegisterNetEvent('eisenach_housing:list', function(rows)
    local options = {}
    for _, h in ipairs(rows) do
        local status = h.owner_citizenid and 'VERKAUFT' or 'FREI'
        options[#options + 1] = { title = h.address,
            description = ('%s | %d Zimmer | %s | %s'):format(h.district, h.rooms, string.format('%.0f Euro', h.price), status),
            onSelect = function()
                SetNewWaypoint(h.x, h.y)
                if not h.owner_citizenid then TriggerServerEvent('eisenach_housing:buy', h.id) end
            end }
    end
    lib.registerContext({ id = 'haeuser', title = 'Haeuser Eisenach (alle kaufbar)', options = options })
    lib.showContext('haeuser')
end)
