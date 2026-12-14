-- Spieldaten aus SQL (eisenach_db-Cache), Reload per /dbreload
CreateThread(function() while not exports.eisenach_db:IsReady() do Wait(100) end Config = exports.eisenach_db:GetConfig('eisenach_housing') end)
AddEventHandler('eisenach_db:reloaded', function() Config = exports.eisenach_db:GetConfig('eisenach_housing') end)

-- Gemeinsame Server-Hilfen (SQL ueber oxmysql, QBox defensiv)
local cooldowns = {}
local function cid(src)
    local ok, p = pcall(function() return exports.qbx_core:GetPlayer(src) end)
    if ok and p and p.PlayerData then return p.PlayerData.citizenid end
    return nil
end
local function player(src)
    local ok, p = pcall(function() return exports.qbx_core:GetPlayer(src) end)
    if ok then return p end return nil
end
local function notify(src, msg, typ)
    TriggerClientEvent('ox_lib:notify', src, { title = 'Eisenach RP', description = msg, type = typ or 'inform' })
end
local function log(category, citizenid, message)
    MySQL.insert.await('INSERT INTO rp_logs (category, citizenid, message) VALUES (?, ?, ?)', { category, citizenid, message })
end
local function cooldown(src, key, seconds)
    local k = src .. ':' .. key
    local now = os.time()
    if cooldowns[k] and cooldowns[k] > now then return false end
    cooldowns[k] = now + seconds
    return true
end
local function near(src, x, y, z, dist)
    local ped = GetPlayerPed(src)
    if ped == 0 then return false end
    local c = GetEntityCoords(ped)
    return #(c - vector3(x, y, z)) <= (dist or 5.0)
end
local function ensureAccount(citizenid)
    local acc = MySQL.single.await('SELECT * FROM rp_accounts WHERE citizenid = ?', { citizenid })
    if not acc then
        local iban = 'DE' .. tostring(math.random(1000000000, 1999999999)) .. tostring(math.random(10000000, 99999999))
        MySQL.insert.await('INSERT INTO rp_accounts (citizenid, iban, balance, cash) VALUES (?, ?, ?, ?)', { citizenid, iban, Config.StartBalance or 0, Config.StartCash or 0 })
        acc = MySQL.single.await('SELECT * FROM rp_accounts WHERE citizenid = ?', { citizenid })
    end
    return acc
end
-- Geld: kind = 'balance' (Konto) oder 'cash' (Bargeld), alles mit Transaktions-Log
local function addMoney(citizenid, kind, amount, reason)
    amount = math.floor(amount * 100) / 100
    if amount <= 0 then return false end
    ensureAccount(citizenid)
    MySQL.update.await('UPDATE rp_accounts SET ' .. kind .. ' = ' .. kind .. ' + ? WHERE citizenid = ?', { amount, citizenid })
    local acc = MySQL.single.await('SELECT * FROM rp_accounts WHERE citizenid = ?', { citizenid })
    MySQL.insert.await('INSERT INTO rp_transactions (citizenid, type, amount, balance_after, reason) VALUES (?, ?, ?, ?, ?)',
        { citizenid, kind == 'balance' and 'einzahlung' or 'bargeld_plus', amount, acc.balance, reason or '' })
    return true
end
local function removeMoney(citizenid, kind, amount, reason)
    amount = math.floor(amount * 100) / 100
    if amount <= 0 then return false end
    local acc = ensureAccount(citizenid)
    if tonumber(acc[kind]) < amount then return false end
    local changed = MySQL.update.await('UPDATE rp_accounts SET ' .. kind .. ' = ' .. kind .. ' - ? WHERE citizenid = ? AND ' .. kind .. ' >= ?', { amount, citizenid, amount })
    if not changed or changed == 0 then return false end
    local after = MySQL.single.await('SELECT * FROM rp_accounts WHERE citizenid = ?', { citizenid })
    MySQL.insert.await('INSERT INTO rp_transactions (citizenid, type, amount, balance_after, reason) VALUES (?, ?, ?, ?, ?)',
        { citizenid, kind == 'balance' and 'auszahlung' or 'bargeld_minus', -amount, after.balance, reason or '' })
    return true
end
local function euro(v) return string.format('%.2f Euro', tonumber(v) or 0) end

local function buyHouse(src, house)
    local citizenid = cid(src); if not citizenid then return end
    if house.owner_citizenid then notify(src, 'Dieses Haus ist schon verkauft.', 'error') return end
    local down = math.floor(tonumber(house.price) * Config.DownPaymentPercent / 100)
    if not removeMoney(citizenid, 'balance', down, 'Haus-Anzahlung ' .. house.address) then
        notify(src, 'Anzahlung noetig: ' .. euro(down) .. ' (Gesamt ' .. euro(house.price) .. ')', 'error') return
    end
    local changed = MySQL.update.await('UPDATE rp_houses SET owner_citizenid = ? WHERE id = ? AND owner_citizenid IS NULL', { citizenid, house.id })
    if not changed or changed == 0 then
        addMoney(citizenid, 'balance', down, 'Rueckerstattung Hauskauf')
        notify(src, 'Haus wurde gerade verkauft.', 'error') return
    end
    MySQL.insert.await('INSERT INTO rp_house_keys (house_id, citizenid) VALUES (?, ?) ON DUPLICATE KEY UPDATE citizenid = citizenid', { house.id, citizenid })
    local rest = tonumber(house.price) - down
    local rate = math.floor(rest * (1 + Config.InterestPercent / 100) / Config.Installments * 100) / 100
    for i = 1, Config.Installments do
        MySQL.insert.await('INSERT INTO rp_house_payments (house_id, citizenid, amount, type, due_at) VALUES (?, ?, ?, ?, DATE_ADD(CURDATE(), INTERVAL ? MONTH))',
            { house.id, citizenid, rate, 'rate', i })
    end
    MySQL.insert.await('INSERT INTO rp_house_payments (house_id, citizenid, amount, type, paid_at) VALUES (?, ?, ?, ?, CURRENT_TIMESTAMP)',
        { house.id, citizenid, down, 'anzahlung' })
    notify(src, 'Haus gekauft: ' .. house.address .. ' | Anzahlung ' .. euro(down) .. ' | ' .. Config.Installments .. ' Raten a ' .. euro(rate), 'success')
    log('haus', citizenid, 'Gekauft: ' .. house.address)
end
RegisterCommand('haeuserliste', function(src, args)
    local rows
    local filter = args[1] and args[1]:lower() or nil
    if filter == 'gotha' or filter == 'eisenach' then
        rows = MySQL.query.await('SELECT * FROM rp_houses WHERE city_key = ? ORDER BY price LIMIT 100', { filter }) or {}
    elseif args[1] then
        rows = MySQL.query.await('SELECT * FROM rp_houses WHERE district LIKE ? OR address LIKE ? ORDER BY price LIMIT 100',
            { '%' .. args[1] .. '%', '%' .. args[1] .. '%' }) or {}
    else
        rows = MySQL.query.await('SELECT * FROM rp_houses ORDER BY city_key, price LIMIT 100') or {}
    end
    TriggerClientEvent('eisenach_housing:list', src, rows)
    notify(src, 'Filter: /haeuserliste eisenach|gotha|Altstadt|Schlossviertel ... Alle Haeuser kaufbar.')
end, false)
RegisterNetEvent('eisenach_housing:buy', function(houseId)
    local house = MySQL.single.await('SELECT * FROM rp_houses WHERE id = ?', { houseId })
    if house then buyHouse(source, house) end
end)
-- Kaufanfrage an JEDEM Wohnhaus
RegisterCommand('hauskauf', function(src, args)
    local citizenid = cid(src); if not citizenid then return end
    local rooms = math.max(1, math.min(tonumber(args[1]) or 3, 10))
    local c = GetEntityCoords(GetPlayerPed(src))
    local nearHouse = MySQL.single.await('SELECT id FROM rp_houses WHERE ABS(x - ?) < 15 AND ABS(y - ?) < 15 LIMIT 1', { c.x, c.y })
    if nearHouse then notify(src, 'Dieses Haus steht im Katalog: /haeuserliste', 'warning') return end
    local price = (Config.BasePrice or 180000) + rooms * (Config.PricePerRoom or 45000)
    local cityKey, cityName, bestDist = 'eisenach', 'Eisenach', nil
    for _, city in ipairs(Config.Cities or {}) do
        local dx, dy = c.x - city.x, c.y - city.y
        local dist = math.sqrt(dx * dx + dy * dy)
        if not bestDist or dist < bestDist then cityKey, cityName, bestDist = city.key, city.name, dist end
    end
    local id = MySQL.insert.await('INSERT INTO rp_house_requests (citizenid, x, y, z, rooms, price_offer, city_key) VALUES (?, ?, ?, ?, ?, ?, ?)',
        { citizenid, c.x, c.y, c.z, rooms, price, cityKey })
    notify(src, ('Kaufanfrage #%d gesendet (%s): %d Zimmer, Preis ca. %s. Makler/Admin prueft (/hausanfragen).'):format(id, cityName, rooms, euro(price)), 'success')
    log('haus', citizenid, 'Kaufanfrage #' .. id)
end, false)
RegisterCommand('hausanfragen', function(src)
    local p = player(src)
    local job = p and p.PlayerData.job and p.PlayerData.job.name
    if job ~= 'makler' and not IsPlayerAceAllowed(src, 'eisenach.admin') then notify(src, 'Nur Makler/Admin.', 'error') return end
    local rows = MySQL.query.await("SELECT * FROM rp_house_requests WHERE status = 'offen' ORDER BY id") or {}
    notify(src, 'Offene Kaufanfragen: ' .. #rows .. '. Genehmigen: /hausgenehmigen ID')
    for _, r in ipairs(rows) do notify(src, '#' .. r.id .. ' ' .. r.citizenid .. ' ' .. r.rooms .. ' Zimmer ' .. euro(r.price_offer)) end
end, false)
RegisterCommand('hausgenehmigen', function(src, args)
    local p = player(src)
    local job = p and p.PlayerData.job and p.PlayerData.job.name
    if job ~= 'makler' and not IsPlayerAceAllowed(src, 'eisenach.admin') then notify(src, 'Nur Makler/Admin.', 'error') return end
    local req = MySQL.single.await("SELECT * FROM rp_house_requests WHERE id = ? AND status = 'offen'", { tonumber(args[1]) or 0 })
    if not req then notify(src, 'Anfrage nicht gefunden.', 'error') return end
    local cityName = req.city_key == 'gotha' and 'Gotha' or 'Eisenach'
    local address = 'Wohnhaus ' .. req.id .. ', ' .. cityName
    local houseId = MySQL.insert.await('INSERT INTO rp_houses (address, district, city_key, price, rooms, garage, x, y, z, monthly_costs) VALUES (?, ?, ?, ?, ?, 0, ?, ?, ?, ?)',
        { address, cityName, req.city_key or 'eisenach', req.price_offer, req.rooms, req.x, req.y, req.z, math.floor(tonumber(req.price_offer) * (Config.MonthlyCostFactor or 0.0012)) })
    MySQL.update.await("UPDATE rp_house_requests SET status = 'genehmigt', decided_by = ? WHERE id = ?", { cid(src), req.id })
    notify(src, 'Haus angelegt: ' .. address .. ' (ID ' .. houseId .. '). Kaeufer kann jetzt kaufen.', 'success')
end, false)
RegisterCommand('haus', function(src)
    local citizenid = cid(src); if not citizenid then return end
    local rows = MySQL.query.await('SELECT * FROM rp_houses WHERE owner_citizenid = ?', { citizenid }) or {}
    notify(src, 'Deine Haeuser: ' .. #rows)
    for _, h in ipairs(rows) do
        local open = MySQL.scalar.await('SELECT COALESCE(SUM(amount),0) FROM rp_house_payments WHERE house_id = ? AND paid_at IS NULL', { h.id }) or 0
        notify(src, h.address .. ' | offene Raten: ' .. euro(open) .. ' | Nebenkosten/Monat: ' .. euro(h.monthly_costs))
    end
    notify(src, '/hausbetreten /hauslager /kleiderschrank /moebel katalog /hausrate /hausschluessel ID /hausverkauf bank /alarmanlage')
end, false)
RegisterCommand('hausrate', function(src)
    local citizenid = cid(src); if not citizenid then return end
    local pay = MySQL.single.await('SELECT * FROM rp_house_payments WHERE citizenid = ? AND paid_at IS NULL ORDER BY due_at LIMIT 1', { citizenid })
    if not pay then notify(src, 'Keine offenen Raten.') return end
    if removeMoney(citizenid, 'balance', tonumber(pay.amount), 'Hausrate') then
        MySQL.update.await('UPDATE rp_house_payments SET paid_at = CURRENT_TIMESTAMP WHERE id = ?', { pay.id })
        notify(src, 'Rate bezahlt: ' .. euro(pay.amount), 'success')
    else notify(src, 'Nicht genug Guthaben: ' .. euro(pay.amount), 'error') end
end, false)
RegisterCommand('hausschluessel', function(src, args)
    local citizenid = cid(src)
    if args[1] == 'entfernen' then
        local target = tonumber(args[2]) or 0; local tc = cid(target)
        local own = citizenid and MySQL.single.await('SELECT * FROM rp_houses WHERE owner_citizenid = ? ORDER BY id LIMIT 1', { citizenid })
        if not own or not tc then notify(src, '/hausschluessel entfernen ID', 'error') return end
        MySQL.update.await('DELETE FROM rp_house_keys WHERE house_id = ? AND citizenid = ?', { own.id, tc })
        notify(src, 'Schluessel entzogen fuer ' .. own.address, 'success'); return
    end
    local target = tonumber(args[1]) or 0; local tc = cid(target)
    if not citizenid or not tc then notify(src, '/hausschluessel ID', 'error') return end
    local house = MySQL.single.await('SELECT * FROM rp_houses WHERE owner_citizenid = ? ORDER BY id LIMIT 1', { citizenid })
    if not house then notify(src, 'Du besitzt kein Haus.', 'error') return end
    MySQL.insert.await('INSERT IGNORE INTO rp_house_keys (house_id, citizenid) VALUES (?, ?)', { house.id, tc })
    notify(src, 'Schluessel gegeben fuer ' .. house.address, 'success')
    notify(target, 'Du hast einen Hausschluessel erhalten: ' .. house.address, 'success')
end, false)
RegisterCommand('hausverkauf', function(src, args)
    local citizenid = cid(src); if not citizenid then return end
    local house = MySQL.single.await('SELECT * FROM rp_houses WHERE owner_citizenid = ? ORDER BY id LIMIT 1', { citizenid })
    if not house then notify(src, 'Du besitzt kein Haus.', 'error') return end
    if args[1] == 'bank' then
        local payout = math.floor(tonumber(house.price) * Config.ResellBankPercent / 100)
        MySQL.update.await('UPDATE rp_houses SET owner_citizenid = NULL WHERE id = ?', { house.id })
        MySQL.update.await('DELETE FROM rp_house_keys WHERE house_id = ?', { house.id })
        MySQL.update.await('DELETE FROM rp_house_storage WHERE house_id = ?', { house.id })
        MySQL.update.await('DELETE FROM rp_house_wardrobe WHERE house_id = ?', { house.id })
        MySQL.update.await('DELETE FROM rp_house_furniture WHERE house_id = ?', { house.id })
        MySQL.update.await('DELETE FROM rp_house_payments WHERE house_id = ? AND paid_at IS NULL', { house.id })
        addMoney(citizenid, 'balance', payout, 'Hausverkauf Bank ' .. house.address)
        notify(src, 'Haus an Bank verkauft: +' .. euro(payout), 'success')
        log('haus', citizenid, 'Verkauft an Bank: ' .. house.address)
    else
        notify(src, '/hausverkauf bank (' .. (Config.ResellBankPercent or 70) .. '% des Preises)')
    end
end, false)
RegisterCommand('alarmanlage', function(src)
    local citizenid = cid(src); if not citizenid then return end
    local house = MySQL.single.await('SELECT * FROM rp_houses WHERE owner_citizenid = ? ORDER BY id LIMIT 1', { citizenid })
    if not house then notify(src, 'Du besitzt kein Haus.', 'error') return end
    if house.alarm == 1 then notify(src, 'Alarmanlage ist schon eingebaut.') return end
    if removeMoney(citizenid, 'balance', Config.AlarmPrice or 2500, 'Alarmanlage') then
        MySQL.update.await('UPDATE rp_houses SET alarm = 1 WHERE id = ?', { house.id })
        notify(src, 'Alarmanlage eingebaut (' .. euro(Config.AlarmPrice or 2500) .. ').', 'success')
    else notify(src, 'Kosten: ' .. euro(Config.AlarmPrice or 2500), 'error') end
end, false)

-- ---------------------------------------------------------------------------
-- v2: Innenraum, Lager, Kleiderschrank und Moebel (alles SQL)
-- ---------------------------------------------------------------------------
local insideHouse = {}

local function dailyProgress(citizenid, key, amount)
    pcall(function() exports.eisenach_wirtschaft:AddDailyProgress(citizenid, key, amount or 1) end)
end

local function houseAccess(citizenid, houseId)
    return MySQL.single.await([[SELECT h.* FROM rp_houses h
        WHERE h.id = ? AND (h.owner_citizenid = ? OR EXISTS (
            SELECT 1 FROM rp_house_keys k WHERE k.house_id = h.id AND k.citizenid = ?))]],
        { houseId, citizenid, citizenid })
end

local function currentHouse(src, citizenid, ownerOnly)
    if insideHouse[src] then
        local house = houseAccess(citizenid, insideHouse[src])
        if house and (not ownerOnly or house.owner_citizenid == citizenid) then return house end
        return nil
    end
    local rows = MySQL.query.await([[SELECT h.* FROM rp_houses h
        WHERE h.owner_citizenid = ? OR EXISTS (
            SELECT 1 FROM rp_house_keys k WHERE k.house_id = h.id AND k.citizenid = ?)
        ORDER BY h.id]], { citizenid, citizenid }) or {}
    local c = GetEntityCoords(GetPlayerPed(src))
    local best, bestDist
    for _, house in ipairs(rows) do
        if not ownerOnly or house.owner_citizenid == citizenid then
            local dx, dy, dz = c.x - house.x, c.y - house.y, c.z - house.z
            local dist = math.sqrt(dx * dx + dy * dy + dz * dz)
            if dist <= Config.EnterDistance and (not bestDist or dist < bestDist) then
                best, bestDist = house, dist
            end
        end
    end
    return best
end

local function validItem(item)
    return type(item) == 'string' and #item >= 2 and #item <= 64 and item:match('^[%w_%-]+$') ~= nil
end

RegisterCommand('hausbetreten', function(src)
    local citizenid = cid(src); if not citizenid then return end
    if insideHouse[src] then notify(src, 'Du bist schon im Haus. /hausverlassen', 'warning') return end
    local house = currentHouse(src, citizenid, false)
    if not house then notify(src, 'Kein eigenes Haus mit Schluessel in der Naehe.', 'error') return end
    insideHouse[src] = house.id
    SetPlayerRoutingBucket(src, 10000 + house.id)
    SetEntityCoords(GetPlayerPed(src), Config.Interior.x, Config.Interior.y, Config.Interior.z, false, false, false, false)
    SetEntityHeading(GetPlayerPed(src), Config.Interior.heading)
    local furniture = MySQL.query.await([[SELECT f.slot, c.label, c.model
        FROM rp_house_furniture f JOIN rp_furniture_catalog c ON c.id = f.furniture_id
        WHERE f.house_id = ? ORDER BY f.slot]], { house.id }) or {}
    TriggerClientEvent('eisenach_housing:furniture', src, furniture)
    notify(src, 'Willkommen zuhause: ' .. house.address .. ' | /hauslager /kleiderschrank /moebel /hausverlassen', 'success')
    dailyProgress(citizenid, 'haus', 1)
end, false)

RegisterCommand('hausverlassen', function(src)
    local citizenid = cid(src); if not citizenid or not insideHouse[src] then return end
    local house = MySQL.single.await('SELECT * FROM rp_houses WHERE id = ?', { insideHouse[src] })
    insideHouse[src] = nil
    SetPlayerRoutingBucket(src, 0)
    TriggerClientEvent('eisenach_housing:furniture', src, {})
    if house then SetEntityCoords(GetPlayerPed(src), house.x, house.y, house.z + 1.0, false, false, false, false) end
    notify(src, 'Haus verlassen.')
end, false)

AddEventHandler('playerDropped', function()
    insideHouse[source] = nil
end)

RegisterCommand('hauslager', function(src, args)
    local citizenid = cid(src); if not citizenid then return end
    if not cooldown(src, 'hauslager', 2) then notify(src, 'Bitte kurz warten.', 'warning') return end
    local house = currentHouse(src, citizenid, false)
    if not house then notify(src, 'Du musst an/in deinem Haus sein.', 'error') return end
    local action = args[1]
    if action == 'einlagern' or action == 'entnehmen' then
        local item = args[2] or ''
        local amount = math.floor(tonumber(args[3]) or 0)
        if not validItem(item) or amount < 1 or amount > 100 then
            notify(src, '/hauslager einlagern|entnehmen ITEM ANZAHL (1-100)', 'error') return
        end
        if action == 'einlagern' then
            local used = tonumber(MySQL.scalar.await('SELECT COALESCE(SUM(amount),0) FROM rp_house_storage WHERE house_id = ?', { house.id })) or 0
            local capacity = math.max(1, tonumber(house.rooms) or 1) * Config.StoragePerRoom
            if used + amount > capacity then notify(src, 'Lager voll: ' .. used .. '/' .. capacity, 'error') return end
            local changed = MySQL.update.await('UPDATE rp_inventory_extra SET amount = amount - ? WHERE citizenid = ? AND item = ? AND amount >= ?',
                { amount, citizenid, item, amount })
            if not changed or changed == 0 then notify(src, 'Item nicht ausreichend im Inventar.', 'error') return end
            local ok = MySQL.transaction.await({
                { query = 'INSERT INTO rp_house_storage (house_id, item, amount) VALUES (?, ?, ?) ON DUPLICATE KEY UPDATE amount = amount + VALUES(amount)',
                  values = { house.id, item, amount } },
                { query = 'INSERT INTO rp_logs (category, citizenid, message) VALUES (?, ?, ?)',
                  values = { 'hauslager', citizenid, ('Einlagern Haus %d: %s x%d'):format(house.id, item, amount) } },
            })
            if not ok then
                MySQL.update.await('UPDATE rp_inventory_extra SET amount = amount + ? WHERE citizenid = ? AND item = ?', { amount, citizenid, item })
                notify(src, 'Einlagern fehlgeschlagen, Item zurueckgegeben.', 'error') return
            end
            notify(src, item .. ' x' .. amount .. ' eingelagert.', 'success')
        else
            local changed = MySQL.update.await('UPDATE rp_house_storage SET amount = amount - ? WHERE house_id = ? AND item = ? AND amount >= ?',
                { amount, house.id, item, amount })
            if not changed or changed == 0 then notify(src, 'Item nicht ausreichend im Hauslager.', 'error') return end
            local ok = MySQL.transaction.await({
                { query = 'INSERT INTO rp_inventory_extra (citizenid, item, amount) VALUES (?, ?, ?) ON DUPLICATE KEY UPDATE amount = amount + VALUES(amount)',
                  values = { citizenid, item, amount } },
                { query = 'INSERT INTO rp_logs (category, citizenid, message) VALUES (?, ?, ?)',
                  values = { 'hauslager', citizenid, ('Entnehmen Haus %d: %s x%d'):format(house.id, item, amount) } },
            })
            if not ok then
                MySQL.update.await('UPDATE rp_house_storage SET amount = amount + ? WHERE house_id = ? AND item = ?', { amount, house.id, item })
                notify(src, 'Entnehmen fehlgeschlagen, Item bleibt im Lager.', 'error') return
            end
            notify(src, item .. ' x' .. amount .. ' entnommen.', 'success')
        end
        dailyProgress(citizenid, 'haus', 1)
        return
    end
    local rows = MySQL.query.await('SELECT item, amount FROM rp_house_storage WHERE house_id = ? AND amount > 0 ORDER BY item', { house.id }) or {}
    local used = tonumber(MySQL.scalar.await('SELECT COALESCE(SUM(amount),0) FROM rp_house_storage WHERE house_id = ?', { house.id })) or 0
    notify(src, ('Hauslager %s: %d/%d belegt'):format(house.address, used, math.max(1, tonumber(house.rooms) or 1) * Config.StoragePerRoom))
    if #rows == 0 then notify(src, 'Lager ist leer. /hauslager einlagern ITEM ANZAHL') end
    for _, row in ipairs(rows) do notify(src, row.item .. ' x' .. row.amount) end
end, false)

RegisterCommand('kleiderschrank', function(src, args)
    local citizenid = cid(src); if not citizenid then return end
    local house = currentHouse(src, citizenid, false)
    if not house then notify(src, 'Du musst an/in deinem Haus sein.', 'error') return end
    local action, name = args[1], args[2]
    if action == 'speichern' and name then
        local outfit = MySQL.single.await('SELECT name FROM rp_outfits WHERE citizenid = ? AND LOWER(name) = LOWER(?)', { citizenid, name })
        if not outfit then notify(src, 'Outfit besitzt du nicht. Siehe /outfit liste', 'error') return end
        MySQL.insert.await('INSERT IGNORE INTO rp_house_wardrobe (house_id, citizenid, outfit_name) VALUES (?, ?, ?)',
            { house.id, citizenid, outfit.name })
        notify(src, 'Outfit im Kleiderschrank gespeichert: ' .. outfit.name, 'success')
    elseif action == 'laden' and name then
        local row = MySQL.single.await([[SELECT w.outfit_name FROM rp_house_wardrobe w
            JOIN rp_outfits o ON o.citizenid = w.citizenid AND o.name = w.outfit_name
            WHERE w.house_id = ? AND w.citizenid = ? AND LOWER(w.outfit_name) = LOWER(?)]],
            { house.id, citizenid, name })
        if not row then notify(src, 'Outfit nicht im Kleiderschrank.', 'error') return end
        MySQL.update.await('UPDATE rp_characters SET current_outfit = ? WHERE citizenid = ?', { row.outfit_name, citizenid })
        notify(src, 'Outfit angezogen: ' .. row.outfit_name, 'success')
    else
        local rows = MySQL.query.await('SELECT outfit_name FROM rp_house_wardrobe WHERE house_id = ? AND citizenid = ? ORDER BY outfit_name',
            { house.id, citizenid }) or {}
        notify(src, 'Kleiderschrank: ' .. (#rows > 0 and table.concat((function()
            local names = {}; for _, r in ipairs(rows) do names[#names + 1] = r.outfit_name end; return names
        end)(), ', ') or 'leer'))
        notify(src, '/kleiderschrank speichern NAME | /kleiderschrank laden NAME')
    end
end, false)

RegisterCommand('moebel', function(src, args)
    local citizenid = cid(src); if not citizenid then return end
    if not cooldown(src, 'moebel', 2) then notify(src, 'Bitte kurz warten.', 'warning') return end
    local house = currentHouse(src, citizenid, false)
    if not house then notify(src, 'Du musst an/in deinem Haus sein.', 'error') return end
    if args[1] == 'kaufen' and args[2] then
        if house.owner_citizenid ~= citizenid then notify(src, 'Nur der Hauseigentuemer kann Moebel kaufen.', 'error') return end
        local item = MySQL.single.await('SELECT * FROM rp_furniture_catalog WHERE id = ? AND active = 1', { args[2] })
        if not item then notify(src, 'Moebel nicht gefunden. /moebel katalog', 'error') return end
        local count = tonumber(MySQL.scalar.await('SELECT COUNT(*) FROM rp_house_furniture WHERE house_id = ?', { house.id })) or 0
        local capacity = math.max(1, tonumber(house.rooms) or 1) * Config.MaxFurniturePerRoom
        if count >= capacity then notify(src, 'Moebel-Limit erreicht: ' .. count .. '/' .. capacity, 'error') return end
        if not removeMoney(citizenid, 'balance', tonumber(item.price), 'Moebel ' .. item.label) then
            notify(src, 'Preis: ' .. euro(item.price), 'error') return
        end
        local nextSlot = tonumber(MySQL.scalar.await('SELECT COALESCE(MAX(slot),0) + 1 FROM rp_house_furniture WHERE house_id = ?', { house.id })) or 1
        local ok, inserted = pcall(function()
            return MySQL.insert.await('INSERT INTO rp_house_furniture (house_id, furniture_id, slot, bought_by) VALUES (?, ?, ?, ?)',
                { house.id, item.id, nextSlot, citizenid })
        end)
        if not ok or not inserted then
            addMoney(citizenid, 'balance', tonumber(item.price), 'Rueckerstattung Moebel')
            notify(src, 'Kauf fehlgeschlagen, Geld zurueckgegeben.', 'error') return
        end
        notify(src, item.label .. ' gekauft und aufgestellt.', 'success')
        if insideHouse[src] then
            local furniture = MySQL.query.await([[SELECT f.slot, c.label, c.model FROM rp_house_furniture f
                JOIN rp_furniture_catalog c ON c.id = f.furniture_id WHERE f.house_id = ? ORDER BY f.slot]], { house.id }) or {}
            TriggerClientEvent('eisenach_housing:furniture', src, furniture)
        end
    elseif args[1] == 'entfernen' then
        if house.owner_citizenid ~= citizenid then notify(src, 'Nur der Hauseigentuemer.', 'error') return end
        local row = MySQL.single.await([[SELECT f.id, c.label, c.price FROM rp_house_furniture f
            JOIN rp_furniture_catalog c ON c.id = f.furniture_id
            WHERE f.house_id = ? AND f.slot = ?]], { house.id, tonumber(args[2]) or 0 })
        if not row then notify(src, '/moebel entfernen SLOT', 'error') return end
        local changed = MySQL.update.await('DELETE FROM rp_house_furniture WHERE id = ? AND house_id = ?', { row.id, house.id })
        if changed and changed > 0 then
            local refund = math.floor(tonumber(row.price) * (Config.FurnitureRefundPercent or 40) / 100 * 100) / 100
            addMoney(citizenid, 'balance', refund, 'Moebel-Verkauf ' .. row.label)
            notify(src, row.label .. ' entfernt, Rueckgabe ' .. euro(refund), 'success')
        end
    elseif args[1] == 'katalog' then
        local rows = MySQL.query.await('SELECT * FROM rp_furniture_catalog WHERE active = 1 ORDER BY price') or {}
        for _, row in ipairs(rows) do notify(src, row.id .. ' - ' .. row.label .. ' - ' .. euro(row.price) .. ' (/moebel kaufen ' .. row.id .. ')') end
    else
        local rows = MySQL.query.await([[SELECT f.slot, c.label FROM rp_house_furniture f
            JOIN rp_furniture_catalog c ON c.id = f.furniture_id WHERE f.house_id = ? ORDER BY f.slot]], { house.id }) or {}
        notify(src, 'Moebel in ' .. house.address .. ': ' .. #rows)
        for _, row in ipairs(rows) do notify(src, 'Slot ' .. row.slot .. ': ' .. row.label) end
        notify(src, '/moebel katalog | /moebel kaufen ID | /moebel entfernen SLOT')
    end
end, false)
