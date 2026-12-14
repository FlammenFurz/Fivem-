-- Eisenach RP: Aktivitaeten/Crime Client (100% Selfmade).
-- Orte/Aktivitaeten kommen per SQL-Sync vom Server. NPC-Zeugen-Ereignisse
-- werden hier erkannt und serverseitig geprueft (Chance/Cooldown/SQL).

local Activities = {}
local Locations = {}
local blips = {}
local lastWitness = {}

local function appearance()
    local ped = PlayerPedId()
    local vehicle = GetVehiclePedIsIn(ped, false)
    local plate, model = '', ''
    if vehicle ~= 0 then
        plate = GetVehicleNumberPlateText(vehicle) or ''
        model = GetDisplayNameFromVehicleModel(GetEntityModel(vehicle)) or ''
    end
    local maskDrawable = GetPedDrawableVariation(ped, 1)
    return {
        top = GetPedDrawableVariation(ped, 11),
        pants = GetPedDrawableVariation(ped, 4),
        shoes = GetPedDrawableVariation(ped, 6),
        hat = GetPedPropIndex(ped, 0),
        hair = GetPedDrawableVariation(ped, 2),
        masked = maskDrawable ~= nil and maskDrawable > 0,
        weapon = IsPedArmed(ped, 7),
        plate = plate,
        vehicleModel = model,
    }
end

local function startActivity(key)
    TriggerServerEvent('eisenach_aktivitaeten:start', key, appearance())
end

RegisterNetEvent('eisenach_aktivitaeten:startWithAppearance', function(key)
    startActivity(key)
end)

RegisterNetEvent('eisenach_aktivitaeten:sync', function(activities, locations)
    Activities = activities or {}
    Locations = locations or {}
    for _, blip in ipairs(blips) do RemoveBlip(blip) end
    blips = {}
    for _, loc in pairs(Locations) do
        if loc.category == 'activity' then
            local blip = AddBlipForCoord(loc.x + 0.0, loc.y + 0.0, loc.z + 0.0)
            SetBlipSprite(blip, tonumber(loc.sprite) or 1)
            SetBlipColour(blip, tonumber(loc.color) or 5)
            SetBlipScale(blip, 0.75)
            SetBlipAsShortRange(blip, true)
            BeginTextCommandSetBlipName('STRING')
            AddTextComponentString(loc.name)
            EndTextCommandSetBlipName(blip)
            blips[#blips + 1] = blip
        end
    end
end)

RegisterNetEvent('eisenach_aktivitaeten:menu', function(rows)
    local options = {}
    for _, row in ipairs(rows or {}) do
        options[#options + 1] = {
            title = row.label,
            description = ('%s | %s | Team %s-%s, Polizei %s, %ss%s'):format(
                row.description or '', row.locName or '', row.minTeam, row.maxTeam,
                row.minPolice, row.duration,
                row.requiredItem ~= '' and (', braucht ' .. row.requiredItem) or ''),
            icon = row.category == 'crime' and 'fa-solid fa-mask' or 'fa-solid fa-star',
            onSelect = function()
                if row.x and row.y then SetNewWaypoint(row.x + 0.0, row.y + 0.0) end
                lib.notify({ title = 'Eisenach RP', description = 'Wegpunkt gesetzt. Am Ort [E] drücken oder /aktivitaet ' .. row.key, type = 'inform' })
            end,
        }
    end
    lib.registerContext({ id = 'eisenach_aktivitaeten', title = 'Aktivitäten Eisenach/Gotha', options = options })
    lib.showContext('eisenach_aktivitaeten')
end)

local function menuAtLocation(loc)
    local options = {}
    for key, a in pairs(Activities) do
        if a.loc_key == loc.loc_key then
            options[#options + 1] = {
                title = a.label,
                description = a.description,
                icon = a.category == 'crime' and 'fa-solid fa-mask' or 'fa-solid fa-star',
                onSelect = function() startActivity(key) end,
            }
        end
    end
    if #options == 0 then return end
    table.sort(options, function(a, b) return a.title < b.title end)
    lib.registerContext({ id = 'eisenach_aktivitaet_ort', title = loc.name, options = options })
    lib.showContext('eisenach_aktivitaet_ort')
end

CreateThread(function()
    TriggerServerEvent('eisenach_aktivitaeten:requestSync')
    while true do
        local sleep = 750
        local ped = PlayerPedId()
        local coords = GetEntityCoords(ped)
        for _, loc in pairs(Locations) do
            if loc.category == 'activity' then
                local dist = #(coords - vector3(loc.x + 0.0, loc.y + 0.0, loc.z + 0.0))
                if dist < (Config.markerDistance or 25.0) then
                    sleep = 0
                    DrawMarker(2, loc.x + 0.0, loc.y + 0.0, loc.z + 0.7, 0.0, 0.0, 0.0, 0.0, 180.0, 0.0,
                        0.45, 0.45, 0.45, 201, 162, 39, 180, false, true, 2, false, nil, nil, false)
                    if dist < (Config.interactDistance or 3.0) then
                        lib.showTextUI('[E] ' .. loc.name)
                        if IsControlJustReleased(0, 38) then
                            lib.hideTextUI()
                            menuAtLocation(loc)
                            Wait(500)
                        end
                    end
                end
            end
        end
        if sleep > 0 then lib.hideTextUI() end
        Wait(sleep)
    end
end)

RegisterNetEvent('eisenach_aktivitaeten:minigame', function(sessionId, kind, label)
    CreateThread(function()
        local title = kind == 'tresor' and 'Tresor-Hack' or (kind == 'vitrine' and 'Vitrine knacken' or 'Schloss knacken')
        lib.notify({ title = title, description = label .. ': Minigame läuft.', type = 'inform' })
        local success = false
        if lib.skillCheck then
            success = lib.skillCheck({ 'easy', 'medium', 'medium' }, { 'w', 'a', 's', 'd' })
        else
            success = lib.progressBar({ duration = 8000, label = title, canCancel = true,
                disable = { move = true, car = true, combat = true } })
        end
        TriggerServerEvent('eisenach_aktivitaeten:minigameResult', sessionId, success == true)
    end)
end)

RegisterNetEvent('eisenach_aktivitaeten:waypoint', function(x, y)
    if x and y then SetNewWaypoint(x + 0.0, y + 0.0) end
end)

RegisterNetEvent('eisenach_aktivitaeten:alarmBlip', function(x, y, z, label)
    local blip = AddBlipForCoord(x + 0.0, y + 0.0, z + 0.0)
    SetBlipSprite(blip, 161)
    SetBlipColour(blip, 1)
    SetBlipScale(blip, 1.1)
    SetBlipFlashes(blip, true)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentString(label or 'Einsatz')
    EndTextCommandSetBlipName(blip)
    SetNewWaypoint(x + 0.0, y + 0.0)
    CreateThread(function() Wait(120000) RemoveBlip(blip) end)
end)

RegisterNetEvent('eisenach_aktivitaeten:teleport', function(x, y, z)
    SetEntityCoords(PlayerPedId(), x + 0.0, y + 0.0, z + 0.0, false, false, false, false)
end)

RegisterNetEvent('eisenach_aktivitaeten:spawnBike', function()
    local ped = PlayerPedId()
    local coords = GetEntityCoords(ped)
    local model = GetHashKey('bmx')
    RequestModel(model)
    while not HasModelLoaded(model) do Wait(50) end
    local bike = CreateVehicle(model, coords.x + 2.0, coords.y, coords.z, GetEntityHeading(ped), true, false)
    SetPedIntoVehicle(ped, bike, -1)
    SetModelAsNoLongerNeeded(model)
end)

local function witness(eventType)
    local now = GetGameTimer()
    if lastWitness[eventType] and now - lastWitness[eventType] < 20000 then return end
    lastWitness[eventType] = now
    TriggerServerEvent('eisenach_aktivitaeten:witnessEvent', eventType, appearance())
end

-- NPC-Zeugen-Erkennung: Schüsse, Schlägerei, Unfall, Verletzte.
CreateThread(function()
    local lastVehicleHealth = nil
    local lastHealth = nil
    while true do
        Wait(700)
        local ped = PlayerPedId()
        if DoesEntityExist(ped) then
            if IsPedShooting(ped) then witness('schuesse') end
            if IsPedInMeleeCombat(ped) then witness('schlaegerei') end
            local health = GetEntityHealth(ped)
            if lastHealth and health < lastHealth - 25 and health > 0 then witness('verletzte') end
            if IsEntityDead(ped) then witness('verletzte') end
            lastHealth = health
            local vehicle = GetVehiclePedIsIn(ped, false)
            if vehicle ~= 0 and GetPedInVehicleSeat(vehicle, -1) == ped then
                local bodyHealth = GetVehicleBodyHealth(vehicle)
                if lastVehicleHealth and bodyHealth < lastVehicleHealth - 80 and GetEntitySpeed(vehicle) > 3.0 then
                    witness('unfall')
                end
                lastVehicleHealth = bodyHealth
            else
                lastVehicleHealth = nil
            end
        end
    end
end)
