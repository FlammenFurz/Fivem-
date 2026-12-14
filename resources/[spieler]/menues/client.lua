-- Eisenach RP v17 Menues: F1 Hauptmenue, alle Bereiche, Suche/Favoriten/Verlauf,
-- ox_target an Orten (SQL) + [E]-Fallback. ESC schliesst, Maus + Tastatur.
local open = false
local targets = {}
local zoneIds = {}

local function setOpen(state, category, search)
    open = state
    SetNuiFocus(state, state)
    SendNUIMessage({ action = state and 'open' or 'close', category = category or 'haupt', search = search or '' })
    if state then
        local data = lib.callback.await('menues:getAll', false)
        if data then SendNUIMessage({ action = 'data', data = data }) end
    end
end

RegisterCommand('menu', function() setOpen(not open, 'haupt') end, false)
RegisterKeyMapping('menu', 'Eisenach RP Hauptmenue', 'keyboard', 'F1')
RegisterNetEvent('menues:open', function(category) setOpen(true, category or 'haupt') end)
RegisterNetEvent('menues:openSearch', function(term) setOpen(true, 'haupt', term or '') end)
exports('OpenMenu', function(category) setOpen(true, category or 'haupt') end)

RegisterNUICallback('close', function(_, cb) setOpen(false) cb('ok') end)
RegisterNUICallback('select', function(data, cb)
    setOpen(false)
    if data and data.menu_key then TriggerServerEvent('menues:logUse', data.menu_key) end
    if data and data.command and data.command ~= '' then ExecuteCommand(data.command) end
    cb('ok')
end)
RegisterNUICallback('favorite', function(data, cb)
    local state = false
    if data and data.menu_key then
        state = lib.callback.await('menues:toggleFavorite', false, data.menu_key)
    end
    cb({ favorite = state == true })
end)

-- ox_target-Zonen an SQL-Orten, oeffnen das passende Bereichs-Menue
local function clearZones()
    if GetResourceState('ox_target') == 'started' then
        for _, id in ipairs(zoneIds) do pcall(function() exports.ox_target:removeZone(id) end) end
    end
    zoneIds = {}
end
local function setupTargets()
    clearZones()
    if GetResourceState('ox_target') ~= 'started' then return end
    for _, t in ipairs(targets) do
        local ok, id = pcall(function()
            return exports.ox_target:addSphereZone({
                coords = vector3(tonumber(t.x) + 0.0, tonumber(t.y) + 0.0, tonumber(t.z) + 0.0),
                radius = tonumber(t.radius) or 3.0,
                debug = false,
                options = { {
                    name = 'eisenach_menu_' .. t.target_key,
                    icon = 'fa-solid fa-bars',
                    label = t.label,
                    onSelect = function() setOpen(true, t.category) end,
                } },
            })
        end)
        if ok and id then zoneIds[#zoneIds + 1] = id end
    end
end

CreateThread(function()
    Wait(2500)
    targets = lib.callback.await('menues:getTargets', false) or {}
    setupTargets()
    -- [E]-Fallback an denselben Orten
    while true do
        local sleep = 600
        if not open and #targets > 0 then
            local coords = GetEntityCoords(PlayerPedId())
            local nearest, nearestDist = nil, 3.0
            for _, t in ipairs(targets) do
                local d = #(coords - vector3(tonumber(t.x) + 0.0, tonumber(t.y) + 0.0, tonumber(t.z) + 0.0))
                if d < nearestDist then nearest, nearestDist = t, d end
            end
            if nearest then
                sleep = 0
                lib.showTextUI('[E] ' .. nearest.label)
                if IsControlJustReleased(0, 38) then
                    lib.hideTextUI()
                    setOpen(true, nearest.category)
                    Wait(500)
                end
            else
                lib.hideTextUI()
            end
        end
        Wait(sleep)
    end
end)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    clearZones()
    if open then SetNuiFocus(false, false) end
    lib.hideTextUI()
end)
