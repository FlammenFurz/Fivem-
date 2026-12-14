-- Eisenach RP v8 Client: ox_target (falls installiert) + [E]-Fallback,
-- lokale NPCs (Performance), Funk via pma-voice, Menues per ox_lib.
local Points, Npcs, TargetEnabled = {}, {}, true
local npcPeds = {}
local zoneIds = {}

local function runHint(hint)
    if not hint or hint == '' then return end
    local cmd = hint:gsub('^/', '')
    ExecuteCommand(cmd)
end

local function clearZones()
    if GetResourceState('ox_target') == 'started' then
        for _, id in ipairs(zoneIds) do pcall(function() exports.ox_target:removeZone(id) end) end
    end
    zoneIds = {}
end

local function setupTarget()
    clearZones()
    if not TargetEnabled or GetResourceState('ox_target') ~= 'started' then return end
    for _, p in ipairs(Points) do
        local ok, id = pcall(function()
            return exports.ox_target:addSphereZone({
                coords = vector3(tonumber(p.x) + 0.0, tonumber(p.y) + 0.0, tonumber(p.z) + 0.0),
                radius = tonumber(p.radius) or 2.5,
                debug = false,
                options = { {
                    name = 'eisenach_' .. p.point_key,
                    icon = p.icon or 'fa-solid fa-hand',
                    label = p.label,
                    onSelect = function() runHint(p.command_hint) end,
                } },
            })
        end)
        if ok and id then zoneIds[#zoneIds + 1] = id end
    end
    for _, n in ipairs(Npcs) do
        local ok, id = pcall(function()
            return exports.ox_target:addSphereZone({
                coords = vector3(tonumber(n.x) + 0.0, tonumber(n.y) + 0.0, tonumber(n.z) + 0.0),
                radius = 2.0, debug = false,
                options = { {
                    name = 'eisenach_npc_' .. n.npc_key,
                    icon = 'fa-solid fa-comments',
                    label = 'Mit ' .. n.name .. ' sprechen',
                    onSelect = function() TriggerServerEvent('eisenach_extras:npcTalk', n.npc_key) end,
                } },
            })
        end)
        if ok and id then zoneIds[#zoneIds + 1] = id end
    end
end

local function spawnNpcs()
    for _, ped in pairs(npcPeds) do if DoesEntityExist(ped) then DeleteEntity(ped) end end
    npcPeds = {}
    for _, n in ipairs(Npcs) do
        CreateThread(function()
            local model = joaat(n.model)
            RequestModel(model)
            local timeout = 0
            while not HasModelLoaded(model) and timeout < 100 do Wait(50); timeout = timeout + 1 end
            if HasModelLoaded(model) then
                -- Lokaler Ped (nicht Netzwerk), eingefroren + unverwundbar: Performance
                local ped = CreatePed(4, model, tonumber(n.x) + 0.0, tonumber(n.y) + 0.0, tonumber(n.z) + 0.0,
                    tonumber(n.heading) or 0.0, false, true)
                FreezeEntityPosition(ped, true)
                SetEntityInvincible(ped, true)
                SetBlockingOfNonTemporaryEvents(ped, true)
                npcPeds[n.npc_key] = ped
                SetModelAsNoLongerNeeded(model)
            end
        end)
    end
end

RegisterNetEvent('eisenach_extras:sync', function(points, npcs, targetEnabled)
    Points, Npcs, TargetEnabled = points or {}, npcs or {}, targetEnabled ~= false
    setupTarget()
    spawnNpcs()
end)

CreateThread(function()
    Wait(2000)
    TriggerServerEvent('eisenach_extras:requestSync')
    -- [E]-Fallback, wenn ox_target fehlt oder nicht genutzt wird
    while true do
        local sleep = 500
        local coords = GetEntityCoords(PlayerPedId())
        local nearest, nearestDist, nearestNpc = nil, 3.0, nil
        for _, p in ipairs(Points) do
            local d = #(coords - vector3(tonumber(p.x) + 0.0, tonumber(p.y) + 0.0, tonumber(p.z) + 0.0))
            if d < nearestDist then nearest, nearestDist, nearestNpc = p, d, nil end
        end
        for _, n in ipairs(Npcs) do
            local d = #(coords - vector3(tonumber(n.x) + 0.0, tonumber(n.y) + 0.0, tonumber(n.z) + 0.0))
            if d < nearestDist then nearest, nearestDist, nearestNpc = n, d, n end
        end
        if nearest then
            sleep = 0
            local label = nearestNpc and ('Mit ' .. nearest.name .. ' sprechen') or nearest.label
            lib.showTextUI('[E] ' .. label)
            if IsControlJustReleased(0, 38) then
                if nearestNpc then TriggerServerEvent('eisenach_extras:npcTalk', nearest.npc_key)
                else runHint(nearest.command_hint) end
                Wait(500)
            end
        else
            lib.hideTextUI()
        end
        Wait(sleep)
    end
end)

-- Funk ueber pma-voice (falls installiert), sonst nur Anzeige
RegisterNetEvent('eisenach_extras:radio', function(channel)
    if GetResourceState('pma-voice') == 'started' then
        pcall(function() exports['pma-voice']:setRadioChannel(channel) end)
        pcall(function() exports['pma-voice']:setVoiceProperty('radioEnabled', channel > 0) end)
    end
end)

RegisterNetEvent('eisenach_extras:waypoint', function(x, y, label)
    SetNewWaypoint(tonumber(x) + 0.0, tonumber(y) + 0.0)
    lib.notify({ title = 'Eisenach RP', description = 'Wegpunkt gesetzt: ' .. tostring(label), type = 'inform' })
end)

RegisterNetEvent('eisenach_extras:appearance', function()
    -- illenium-appearance oeffnen (Integration, Outfits bleiben SQL)
    TriggerEvent('illenium-appearance:client:openClothingShopMenu')
end)

RegisterNetEvent('eisenach_extras:tuningMenu', function(plate, rows, installed)
    local done = {}
    for _, r in ipairs(installed or {}) do done[r.tuning_key] = true end
    local options = {}
    for _, part in ipairs(rows or {}) do
        options[#options + 1] = {
            title = part.label .. (done[part.tuning_key] and ' (eingebaut)' or ''),
            description = part.category .. ' - ' .. string.format('%.0f Euro', tonumber(part.price) or 0),
            disabled = done[part.tuning_key] == true,
            onSelect = function() TriggerServerEvent('eisenach_extras:tuningBuy', plate, part.tuning_key) end,
        }
    end
    lib.registerContext({ id = 'eisenach_tuning', title = 'Tuning ' .. plate, options = options })
    lib.showContext('eisenach_tuning')
end)

RegisterNetEvent('eisenach_extras:applyTuning', function(part)
    local vehicle = GetVehiclePedIsIn(PlayerPedId(), false)
    if vehicle == 0 then vehicle = GetClosestVehicle(GetEntityCoords(PlayerPedId()), 6.0, 0, 71) end
    if vehicle ~= 0 and tonumber(part.mod_type) and tonumber(part.mod_type) >= 0 then
        SetVehicleModKit(vehicle, 0)
        if tonumber(part.mod_type) == 18 then ToggleVehicleMod(vehicle, 18, true)
        else SetVehicleMod(vehicle, tonumber(part.mod_type), tonumber(part.mod_index) or 0, false) end
    end
end)

RegisterNetEvent('eisenach_extras:npcMenu', function(npc, dialogs, quests, shop)
    local options = {}
    options[#options + 1] = { title = npc.name, description = npc.greeting, disabled = true }
    for _, d in ipairs(dialogs or {}) do
        options[#options + 1] = { title = 'Frage: ' .. d.keyword, description = d.answer }
    end
    for _, q in ipairs(quests or {}) do
        options[#options + 1] = {
            title = 'Quest: ' .. q.label,
            description = q.description .. ' Belohnung: ' .. string.format('%.0f Euro', tonumber(q.reward_money) or 0),
            onSelect = function() TriggerServerEvent('eisenach_extras:npcQuest', q.quest_key) end,
        }
    end
    for _, s in ipairs(shop or {}) do
        if tonumber(s.buy_price) > 0 then
            options[#options + 1] = {
                title = 'Kaufen: ' .. s.label,
                description = string.format('%.2f Euro', tonumber(s.buy_price)),
                onSelect = function() TriggerServerEvent('eisenach_extras:npcShop', npc.npc_key, s.item, true) end,
            }
        end
        if tonumber(s.sell_price) > 0 then
            options[#options + 1] = {
                title = 'Verkaufen: ' .. s.label,
                description = string.format('%.2f Euro', tonumber(s.sell_price)),
                onSelect = function() TriggerServerEvent('eisenach_extras:npcShop', npc.npc_key, s.item, false) end,
            }
        end
    end
    lib.registerContext({ id = 'eisenach_npc', title = npc.name, options = options })
    lib.showContext('eisenach_npc')
end)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    clearZones()
    for _, ped in pairs(npcPeds) do if DoesEntityExist(ped) then DeleteEntity(ped) end end
    lib.hideTextUI()
end)


-- E57-Sirene + Divera-Melder (NUI/WebAudio, eigener Ton)
RegisterNetEvent('eisenach_extras:siren', function(volume, duration, repeats, cityKey)
    SendNUIMessage({ action = 'siren', volume = volume, duration = duration, repeats = repeats })
    lib.notify({ title = 'Feuerwehr', description = 'E57-Sirene ' .. (cityKey == 'gotha' and 'Gotha' or 'Eisenach')
        .. ': Feuerwehr-Alarm in der Stadt!', type = 'error' })
end)
RegisterNetEvent('eisenach_extras:pager', function(faction, alert, volume)
    SendNUIMessage({ action = 'pager', faction = faction, keyword = alert.keyword,
        description = alert.description, priority = alert.priority, city = alert.cityKey,
        siren = alert.siren == true, volume = volume })
    if alert.x and alert.y then SetNewWaypoint(tonumber(alert.x) + 0.0, tonumber(alert.y) + 0.0) end
end)


RegisterNetEvent('eisenach_extras:chainProgress', function(label, duration)
    if lib.progressBar then
        lib.progressBar({ duration = (tonumber(duration) or 30) * 1000, label = label,
            useWhileDead = false, canCancel = true })
    end
end)

RegisterNetEvent('eisenach_extras:handyApps', function(data)
    local options = {}
    local function section(title, lines, hint)
        options[#options + 1] = { title = title, description = #lines > 0 and table.concat(lines, '\n') or 'Keine Eintraege.',
            onSelect = function() if hint then ExecuteCommand(hint:gsub('^/', '')) end end }
    end
    local callLines, smsLines, adLines, newsLines, offerLines, diveraLines = {}, {}, {}, {}, {}, {}
    for _, c in ipairs(data.calls or {}) do callLines[#callLines + 1] = '#' .. c.id .. ' ' .. tostring(c.status) end
    for _, m in ipairs(data.sms or {}) do smsLines[#smsLines + 1] = tostring(m.body or m.message or ''):sub(1, 60) end
    for _, a in ipairs(data.ads or {}) do adLines[#adLines + 1] = a.title .. (a.price and (' - ' .. a.price .. ' Euro') or '') end
    for _, n in ipairs(data.news or {}) do newsLines[#newsLines + 1] = n.title end
    for _, o in ipairs(data.offers or {}) do offerLines[#offerLines + 1] = o.title end
    for _, d in ipairs(data.divera or {}) do diveraLines[#diveraLines + 1] = '#' .. d.id .. ' ' .. d.keyword .. ' P' .. d.priority end
    section('Anrufe', callLines, '/anrufe')
    section('SMS', smsLines, '/sms')
    section('Sparkasse / Bank', { 'Konto: ' .. string.format('%.2f Euro', tonumber(data.balance) or 0),
        'Bargeld: ' .. string.format('%.2f Euro', tonumber(data.cash) or 0) }, '/bankmenu')
    section('Kleinanzeigen', adLines, '/kleinanzeigen')
    section('Stadtnachrichten', newsLines, '/news')
    section('Jobangebote', offerLines, '/auftrag')
    section('Divera Melder', diveraLines, '/melder status')
    section('Wetter', { 'Eisenach: wechselhaft, Wartburg-Blick klar.' }, '/wetter')
    lib.registerContext({ id = 'eisenach_handyapps', title = 'Handy-Apps', options = options })
    lib.showContext('eisenach_handyapps')
end)
