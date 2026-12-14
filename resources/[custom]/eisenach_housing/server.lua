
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
        MySQL.insert.await('INSERT INTO rp_accounts (citizenid, iban, balance, cash) VALUES (?, ?, 1000.00, 500.00)', { citizenid, iban })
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
    if args[1] then
        rows = MySQL.query.await('SELECT * FROM rp_houses WHERE district LIKE ? ORDER BY price LIMIT 40', { '%' .. args[1] .. '%' }) or {}
    else
        rows = MySQL.query.await('SELECT * FROM rp_houses ORDER BY price LIMIT 40') or {}
    end
    TriggerClientEvent('eisenach_housing:list', src, rows)
    notify(src, 'Filter: /haeuserliste Altstadt|Nordstadt|Villenviertel ...')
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
    local price = 180000 + rooms * 45000
    local id = MySQL.insert.await('INSERT INTO rp_house_requests (citizenid, x, y, z, rooms, price_offer) VALUES (?, ?, ?, ?, ?, ?)',
        { citizenid, c.x, c.y, c.z, rooms, price })
    notify(src, ('Kaufanfrage #%d gesendet: %d Zimmer, Preis ca. %s. Makler/Admin prueft (/hausanfragen).'):format(id, rooms, euro(price)), 'success')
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
    local address = 'Wohnhaus ' .. req.id .. ', Eisenach'
    local houseId = MySQL.insert.await('INSERT INTO rp_houses (address, district, price, rooms, garage, x, y, z, monthly_costs) VALUES (?, ?, ?, ?, 0, ?, ?, ?, ?)',
        { address, 'Eisenach', req.price_offer, req.rooms, req.x, req.y, req.z, math.floor(tonumber(req.price_offer) * 0.0012) })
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
    notify(src, '/hausrate zahlen, /hausschluessel ID, /hausverkauf bank, /alarmanlage')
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
    local citizenid = cid(src); local target = tonumber(args[1]) or 0; local tc = cid(target)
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
        MySQL.update.await('DELETE FROM rp_house_payments WHERE house_id = ? AND paid_at IS NULL', { house.id })
        addMoney(citizenid, 'balance', payout, 'Hausverkauf Bank ' .. house.address)
        notify(src, 'Haus an Bank verkauft: +' .. euro(payout), 'success')
        log('haus', citizenid, 'Verkauft an Bank: ' .. house.address)
    else
        notify(src, '/hausverkauf bank (70% des Preises)')
    end
end, false)
RegisterCommand('alarmanlage', function(src)
    local citizenid = cid(src); if not citizenid then return end
    local house = MySQL.single.await('SELECT * FROM rp_houses WHERE owner_citizenid = ? ORDER BY id LIMIT 1', { citizenid })
    if not house then notify(src, 'Du besitzt kein Haus.', 'error') return end
    if house.alarm == 1 then notify(src, 'Alarmanlage ist schon eingebaut.') return end
    if removeMoney(citizenid, 'balance', 2500, 'Alarmanlage') then
        MySQL.update.await('UPDATE rp_houses SET alarm = 1 WHERE id = ?', { house.id })
        notify(src, 'Alarmanlage eingebaut (2.500 Euro).', 'success')
    else notify(src, 'Kosten: 2.500 Euro.', 'error') end
end, false)
