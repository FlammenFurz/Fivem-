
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

local noclip, invisible, godmode = false, false, false
RegisterNetEvent('eisenach_admin:noclip', function()
    noclip = not noclip
    local ped = PlayerPedId()
    SetEntityInvincible(ped, noclip)
    SetEntityVisible(ped, not noclip, false)
    notify(noclip and 'NoClip an (WASD + Maus, Shift schnell).' or 'NoClip aus.')
    CreateThread(function()
        while noclip do
            local p = PlayerPedId(); local c = GetEntityCoords(p)
            local speed = IsControlPressed(0, 21) and 2.0 or 0.6
            local fwd = GetEntityForwardVector(p)
            if IsControlPressed(0, 32) then c = c + fwd * speed end
            if IsControlPressed(0, 33) then c = c - fwd * speed end
            if IsControlPressed(0, 22) then c = c + vector3(0, 0, speed) end
            if IsControlPressed(0, 36) then c = c - vector3(0, 0, speed) end
            SetEntityCoordsNoOffset(p, c.x, c.y, c.z, true, true, true)
            Wait(0)
        end
    end)
end)
RegisterNetEvent('eisenach_admin:toggle', function(what)
    local ped = PlayerPedId()
    if what == 'invisible' then invisible = not invisible; SetEntityVisible(ped, not invisible, false); notify('Unsichtbar: ' .. tostring(invisible)) end
    if what == 'godmode' then godmode = not godmode; SetEntityInvincible(ped, godmode); notify('Godmode: ' .. tostring(godmode)) end
    if what == 'heal' then SetEntityHealth(ped, 200); notify('Geheilt.', 'success') end
    if what == 'freeze' then FreezeEntityPosition(ped, true); notify('Du wurdest eingefroren.', 'warning') end
    if what == 'unfreeze' then FreezeEntityPosition(ped, false); notify('Aufgetaut.') end
end)
RegisterNetEvent('eisenach_admin:teleport', function(x, y, z)
    SetEntityCoords(PlayerPedId(), x, y, z, false, false, false, false)
end)

RegisterNetEvent('eisenach_admin:weather', function(w) SetWeatherTypeNowPersist(w) end)
RegisterNetEvent('eisenach_admin:time', function(h) NetworkOverrideClockTime(h, 0, 0) end)
