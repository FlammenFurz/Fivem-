-- Eisenach RP v24 Inventar: eigenes Menue F2, ox_inventory-Anbindung,
-- Gewichtsbeschraenkung aus SQL, Rucksack/Tasche als Item erhoeht
-- Limit, schwere Items blockieren Aufnahme, Hotbar, Lager getrennt
-- (persoenlich/Haus/Fahrzeug), alles SQL, 100% Selfmade.
local TITLE = 'Inventar Eisenach RP'

local function cid(src)
    local ok, p = pcall(function() return exports.qbx_core:GetPlayer(src) end)
    if ok and p and p.PlayerData then return p.PlayerData.citizenid end
    return nil
end
local function notify(src, msg, typ)
    if src == 0 then print(('[%s] %s'):format(TITLE, msg)) return end
    TriggerClientEvent('ox_lib:notify', src, { title = TITLE, description = msg, type = typ or 'inform' })
end
local function setting(key, fallback)
    local ok, v = pcall(function() return exports.datenbank:GetSetting(key) end)
    if ok and tonumber(v) then return tonumber(v) end
    return fallback
end
local function itemDef(item)
    return MySQL.single.await('SELECT * FROM rp_items WHERE item_key = ? AND active = 1', { item })
end
local function itemCount(src, item)
    local ok, count = pcall(function() return exports.ox_inventory:Search(src, 'count', item) end)
    if ok and tonumber(count) then return math.floor(tonumber(count)) end
    return 0
end
local function ownItems(src)
    local ok, items = pcall(function() return exports.ox_inventory:GetInventoryItems(src) end)
    local out = {}
    if ok and type(items) == 'table' then
        for _, it in pairs(items) do
            if it and it.name and (tonumber(it.count) or 0) > 0 then
                out[#out + 1] = { name = it.name, count = math.floor(tonumber(it.count) or 1) }
            end
        end
    end
    return out
end
local function weightInfo(src)
    local base = math.max(1000, math.floor(setting('inventory_max_weight_g', 30000)))
    local bonus = 0
    if itemCount(src, 'rucksack') > 0 then
        bonus = bonus + math.floor(setting('inventory_rucksack_bonus_g', 15000))
    end
    if itemCount(src, 'tasche') > 0 then
        bonus = bonus + math.floor(setting('inventory_tasche_bonus_g', 8000))
    end
    local current, items = 0, {}
    for _, it in ipairs(ownItems(src)) do
        local def = itemDef(it.name)
        local w = def and math.max(0, math.floor(tonumber(def.weight) or 0)) or 0
        current = current + w * it.count
        items[#items + 1] = {
            name = it.name, count = it.count,
            label = def and def.label or it.name,
            category = def and def.category or 'Item',
            weightKg = ('%.1f'):format(w * it.count / 1000),
        }
    end
    table.sort(items, function(a, b) return a.label < b.label end)
    return current, base + bonus, bonus, items
end
local function canCarry(src, item, amount)
    local def = itemDef(item)
    if not def then return false, 'Unbekanntes Item.' end
    local current, maxWeight = weightInfo(src)
    local add = math.max(0, math.floor(tonumber(def.weight) or 0)) * math.max(1, amount or 1)
    if current + add > maxWeight then
        return false, ('Inventar voll: %.1f / %.1f kg. %s wiegt %.1f kg. Rucksack/Tasche erhoeht das Limit.')
            :format(current / 1000, maxWeight / 1000, def.label, add / 1000)
    end
    return true
end
exports('CanCarry', canCarry)
exports('WeightInfo', function(src)
    local current, maxWeight, bonus = weightInfo(src)
    return current, maxWeight, bonus
end)
local function addLog(c, action, item, amount, targetCid)
    MySQL.insert.await([[
        INSERT INTO rp_inventory_log (citizenid, action, item_key, amount, target_citizenid)
        VALUES (?, ?, ?, ?, ?)]], { c, action, item or '', amount or 0, targetCid or '' })
end
local function nearPlayer(src, target, maxDist)
    local a, b = GetPlayerPed(src), GetPlayerPed(target)
    if not a or a == 0 or not b or b == 0 then return false end
    return #(GetEntityCoords(a) - GetEntityCoords(b)) <= (maxDist or 5.0)
end

RegisterNetEvent('inventar:open', function()
    local src = source
    if not cid(src) then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    local current, maxWeight, bonus, items = weightInfo(src)
    local warnPercent = math.min(100, math.max(50, math.floor(setting('inventory_warn_percent', 90))))
    local full = current >= maxWeight
    if full or current * 100 >= maxWeight * warnPercent then
        notify(src, ('Warnung: Inventar %s (%.1f / %.1f kg). Schwere Items blockieren die Aufnahme.')
            :format(full and 'VOLL' or 'fast voll', current / 1000, maxWeight / 1000), 'error')
    end
    TriggerClientEvent('inventar:menu', src, {
        items = items, full = full, bonus = bonus > 0,
        weightKg = ('%.1f'):format(current / 1000),
        maxKg = ('%.1f'):format(maxWeight / 1000),
        bonusKg = ('%.1f'):format(bonus / 1000),
    })
end)

RegisterCommand('itemnutzen', function(src, args)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    local item = args[1] and args[1]:lower() or nil
    if not item or itemCount(src, item) <= 0 then
        notify(src, 'Nutzung: /itemnutzen ITEM (muss im Inventar sein)', 'error') return
    end
    local def = itemDef(item)
    local ok = pcall(function() return exports.ox_inventory:UseItem(src, item) end)
    addLog(c, 'nutzen', item, 1)
    notify(src, ok and ('Benutzt: %s'):format(def and def.label or item)
        or ('%s: %s'):format(def and def.label or item, def and def.description or ''),
        ok and 'success' or 'inform')
end, false)

RegisterCommand('itemzeigen', function(src, args)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    local target, item = tonumber(args[1]), args[2] and args[2]:lower() or nil
    if not target or not item or itemCount(src, item) <= 0 then
        notify(src, 'Nutzung: /itemzeigen SPIELER_ID ITEM', 'error') return
    end
    if not cid(target) or not nearPlayer(src, target, setting('inventory_show_distance', 5)) then
        notify(src, 'Spieler muss online und in deiner Naehe sein.', 'error') return
    end
    local def = itemDef(item)
    notify(target, ('Dir wird gezeigt: %s - %s'):format(def and def.label or item, def and def.description or ''))
    addLog(c, 'zeigen', item, 1, cid(target))
    notify(src, ('Gezeigt: %s'):format(def and def.label or item), 'success')
end, false)

RegisterCommand('itemgeben', function(src, args)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    local target, item = tonumber(args[1]), args[2] and args[2]:lower() or nil
    local amount = math.max(1, math.floor(tonumber(args[3]) or 1))
    if not target or not item or itemCount(src, item) < amount then
        notify(src, 'Nutzung: /itemgeben SPIELER_ID ITEM [ANZAHL]', 'error') return
    end
    local tc = cid(target)
    if not tc or not nearPlayer(src, target, setting('inventory_show_distance', 5)) then
        notify(src, 'Spieler muss online und in deiner Naehe sein.', 'error') return
    end
    local carry, err = canCarry(target, item, amount)
    if not carry then notify(src, 'Empfaenger: ' .. err, 'error') return end
    local okRemove, removed = pcall(function()
        return exports.ox_inventory:RemoveItem(src, item, amount)
    end)
    if not okRemove or removed == false then notify(src, 'Item konnte nicht gegeben werden.', 'error') return end
    local okAdd, added = pcall(function()
        return exports.ox_inventory:AddItem(target, item, amount)
    end)
    if not okAdd or added == false then
        pcall(function() return exports.ox_inventory:AddItem(src, item, amount) end)
        notify(src, 'Empfaenger-Inventar voll, Item zurueckgegeben.', 'error') return
    end
    local def = itemDef(item)
    addLog(c, 'geben', item, amount, tc)
    notify(target, ('Erhalten: %d x %s'):format(amount, def and def.label or item), 'success')
    notify(src, ('Gegeben: %d x %s'):format(amount, def and def.label or item), 'success')
end, false)

RegisterCommand('itemwegwerfen', function(src, args)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    local item = args[1] and args[1]:lower() or nil
    local amount = math.max(1, math.floor(tonumber(args[2]) or 1))
    if not item or itemCount(src, item) < amount then
        notify(src, 'Nutzung: /itemwegwerfen ITEM [ANZAHL]', 'error') return
    end
    local def = itemDef(item)
    if def and (def.category == 'dokumente' or def.category == 'Dokumente') then
        notify(src, 'Dokumente kannst du nicht wegwerfen. Verlust beim Buergeramt melden.', 'error') return
    end
    local ok, removed = pcall(function()
        return exports.ox_inventory:RemoveItem(src, item, amount)
    end)
    if not ok or removed == false then notify(src, 'Wegwerfen fehlgeschlagen.', 'error') return end
    addLog(c, 'wegwerfen', item, amount)
    notify(src, ('Weggeworfen: %d x %s'):format(amount, def and def.label or item), 'success')
end, false)

RegisterCommand('hotbar', function(src, args)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    local slot, item = tonumber(args[1]), args[2] and args[2]:lower() or nil
    if slot and item then
        local maxSlots = math.max(1, math.floor(setting('inventory_hotbar_slots', 5)))
        if slot < 1 or slot > maxSlots then
            notify(src, ('Hotbar-Slot 1-%d.'):format(maxSlots), 'error') return
        end
        if itemCount(src, item) <= 0 then
            notify(src, 'Item muss im Inventar sein.', 'error') return
        end
        MySQL.insert.await([[
            INSERT INTO rp_inventory_hotbar (citizenid, slot, item_key) VALUES (?, ?, ?)
            ON DUPLICATE KEY UPDATE item_key = VALUES(item_key)]], { c, slot, item })
        addLog(c, 'hotbar', item, slot)
        notify(src, ('Hotbar Slot %d: %s'):format(slot, item), 'success')
        return
    end
    local rows = MySQL.query.await(
        'SELECT * FROM rp_inventory_hotbar WHERE citizenid = ? ORDER BY slot', { c }) or {}
    local bySlot = {}
    for _, r in ipairs(rows) do bySlot[tonumber(r.slot)] = r end
    local out = {}
    for i = 1, math.max(1, math.floor(setting('inventory_hotbar_slots', 5))) do
        local r = bySlot[i]
        local def = r and itemDef(r.item_key)
        out[#out + 1] = { slot = i, item_key = r and r.item_key or nil,
            label = def and def.label or nil }
    end
    TriggerClientEvent('inventar:hotbar', src, out)
end, false)

local function openPersonalStash(src, stashKey, label, slots, maxWeight)
    pcall(function()
        exports.ox_inventory:RegisterStash(stashKey, label, slots, maxWeight, cid(src))
    end)
    local ok = pcall(function()
        exports.ox_inventory:forceOpenInventory(src, 'stash', stashKey)
    end)
    if not ok then TriggerClientEvent('inventar:openStash', src, stashKey) end
end

RegisterCommand('meinlager', function(src)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    openPersonalStash(src, 'lager_' .. c, 'Mein Lager Eisenach RP',
        math.floor(setting('inventory_stash_slots', 50)),
        math.floor(setting('inventory_stash_max_weight_g', 200000)))
    addLog(c, 'lager', '', 0)
end, false)

RegisterCommand('fahrzeuglager', function(src, args)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    local plate = args[1] and args[1]:upper():gsub('%s+', '') or nil
    if not plate or #plate < 2 then
        notify(src, 'Nutzung: /fahrzeuglager KENNZEICHEN (eigenes Fahrzeug)', 'error') return
    end
    local vehicle = MySQL.single.await([[
        SELECT plate FROM rp_player_vehicles WHERE citizenid = ? AND REPLACE(UPPER(plate), ' ', '') = ?
        LIMIT 1]], { c, plate })
    if not vehicle then
        notify(src, 'Kein eigenes Fahrzeug mit diesem Kennzeichen.', 'error') return
    end
    openPersonalStash(src, 'fahrzeug_' .. plate, 'Fahrzeuglager ' .. plate,
        math.floor(setting('inventory_vehicle_slots', 30)),
        math.floor(setting('inventory_vehicle_max_weight_g', 100000)))
    addLog(c, 'fahrzeuglager', plate, 0)
end, false)
