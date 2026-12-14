-- Spieldaten aus SQL (eisenach_db-Cache), Reload per /dbreload
CreateThread(function() while not exports.eisenach_db:IsReady() do Wait(100) end Config = exports.eisenach_db:GetConfig('eisenach_player') end)
AddEventHandler('eisenach_db:reloaded', function() Config = exports.eisenach_db:GetConfig('eisenach_player') end)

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

-- Bank
RegisterCommand('bankmenu', function(src)
    local citizenid = cid(src); if not citizenid then return end
    local acc = ensureAccount(citizenid)
    notify(src, ('Konto %s | Bargeld %s | IBAN %s. /einzahlen BETRAG, /abheben BETRAG, /ueberweisen ID BETRAG'):format(euro(acc.balance), euro(acc.cash), acc.iban))
end, false)
RegisterCommand('einzahlen', function(src, args)
    local citizenid = cid(src); local amount = tonumber(args[1]) or 0
    if citizenid and removeMoney(citizenid, 'cash', amount, 'Einzahlung') then
        addMoney(citizenid, 'balance', amount, 'Einzahlung'); notify(src, euro(amount) .. ' eingezahlt.', 'success')
    else notify(src, 'Nicht genug Bargeld.', 'error') end
end, false)
RegisterCommand('abheben', function(src, args)
    local citizenid = cid(src); local amount = tonumber(args[1]) or 0
    if citizenid and removeMoney(citizenid, 'balance', amount, 'Abhebung') then
        addMoney(citizenid, 'cash', amount, 'Abhebung'); notify(src, euro(amount) .. ' abgehoben.', 'success')
    else notify(src, 'Nicht genug Guthaben.', 'error') end
end, false)
RegisterCommand('ueberweisen', function(src, args)
    local citizenid = cid(src); local target = tonumber(args[1]) or 0; local amount = tonumber(args[2]) or 0
    local tc = cid(target)
    if not citizenid or not tc or amount <= 0 or amount > (Config.TransferMax or 100000) then notify(src, 'Ungueltig. /ueberweisen ID BETRAG', 'error') return end
    if removeMoney(citizenid, 'balance', amount, 'Ueberweisung an ' .. tc) then
        addMoney(tc, 'balance', amount, 'Ueberweisung von ' .. citizenid)
        notify(src, euro(amount) .. ' ueberwiesen.', 'success'); notify(target, euro(amount) .. ' erhalten.', 'success')
    else notify(src, 'Nicht genug Guthaben.', 'error') end
end, false)
-- Shops (Preise/Bestand aus SQL)
RegisterNetEvent('eisenach_player:shop', function(shopId)
    local items = MySQL.query.await('SELECT s.*, i.label AS item_label, i.description, i.image, i.weight FROM rp_shop_items s JOIN rp_items i ON i.item_key = s.item AND i.active = 1 WHERE s.shop = ? ORDER BY i.label', { shopId })
    TriggerClientEvent('eisenach_player:shopMenu', source, shopId, items or {})
end)
RegisterNetEvent('eisenach_player:buy', function(shopId, item)
    local src = source; local citizenid = cid(src); if not citizenid then return end
    if not cooldown(src, 'buy', 1) then return end
    local row = MySQL.single.await('SELECT * FROM rp_shop_items WHERE shop = ? AND item = ?', { shopId, item })
    if not row or row.stock <= 0 then notify(src, 'Nicht vorraetig.', 'error') return end
    if not removeMoney(citizenid, 'cash', tonumber(row.price), 'Kauf ' .. row.label) then
        notify(src, 'Nicht genug Bargeld.', 'error') return
    end
    MySQL.update.await('UPDATE rp_shop_items SET stock = stock - 1 WHERE id = ?', { row.id })
    MySQL.insert.await('INSERT INTO rp_inventory_extra (citizenid, item, amount) VALUES (?, ?, 1) ON DUPLICATE KEY UPDATE amount = amount + 1', { citizenid, item })
    pcall(function() exports.ox_inventory:AddItem(src, item, 1) end)
    notify(src, row.label .. ' gekauft fuer ' .. euro(row.price), 'success')
end)
-- Essen/Trinken: welche Items wirken, steht in rp_items (need_type/need_amount)
local function consume(src, needType)
    local citizenid = cid(src); if not citizenid then return end
    local rows = MySQL.query.await([[SELECT i.item_key, i.label, i.need_amount, inv.id
        FROM rp_items i JOIN rp_inventory_extra inv ON inv.item = i.item_key
        WHERE inv.citizenid = ? AND inv.amount > 0 AND i.active = 1 AND i.need_type = ?
        ORDER BY i.need_amount DESC]], { citizenid, needType }) or {}
    local row = rows[1]
    if not row then notify(src, 'Nichts Passendes im Inventar. /items zeigt alle Items, kaufen im Shop.', 'error') return end
    MySQL.update.await('UPDATE rp_inventory_extra SET amount = amount - 1 WHERE id = ?', { row.id })
    MySQL.update.await('UPDATE rp_needs SET ' .. needType .. ' = LEAST(100, ' .. needType .. ' + ?) WHERE citizenid = ?', { row.need_amount, citizenid })
    notify(src, row.label .. ' konsumiert. ' .. needType .. ' aufgefuellt.', 'success')
end
RegisterCommand('essen', function(src) consume(src, 'hunger') end, false)
RegisterCommand('trinken', function(src) consume(src, 'thirst') end, false)
-- Fahrschule / TÜV / Lizenzen in SQL
RegisterCommand('fahrschule', function(src)
    local citizenid = cid(src); if not citizenid then return end
    if not near(src, Config.DrivingSchool.x, Config.DrivingSchool.y, Config.DrivingSchool.z, 8.0) then notify(src, 'Du musst an der Fahrschule sein.', 'error') return end
    local total = Config.DrivingSchool.theoryPrice + Config.DrivingSchool.practicePrice
    if not removeMoney(citizenid, 'balance', total, 'Fuehrerschein Klasse B') then notify(src, 'Kosten: ' .. euro(total), 'error') return end
    MySQL.insert.await('INSERT INTO rp_licenses (citizenid, type) VALUES (?, ?) ON DUPLICATE KEY UPDATE issued_at = CURRENT_TIMESTAMP', { citizenid, 'fuehrerschein_b' })
    notify(src, 'Theorie + Praxis bestanden: Fuehrerschein Klasse B erhalten!', 'success')
    log('lizenz', citizenid, 'Fuehrerschein B')
end, false)
RegisterCommand('tuev', function(src, args)
    local citizenid = cid(src); local plate = (args[1] or ''):upper()
    if not citizenid or plate == '' then notify(src, '/tuev KENNZEICHEN', 'error') return end
    local veh = MySQL.single.await('SELECT * FROM rp_player_vehicles WHERE plate = ? AND citizenid = ?', { plate, citizenid })
    if not veh then notify(src, 'Fahrzeug nicht gefunden.', 'error') return end
    if not removeMoney(citizenid, 'cash', Config.Tuev.price, 'Hauptuntersuchung ' .. plate) then notify(src, 'Kosten: ' .. euro(Config.Tuev.price), 'error') return end
    MySQL.update.await('UPDATE rp_player_vehicles SET tuev_until = DATE_ADD(CURDATE(), INTERVAL 2 YEAR) WHERE id = ?', { veh.id })
    MySQL.insert.await('INSERT INTO rp_tuev (plate, citizenid, result, valid_until) VALUES (?, ?, ?, DATE_ADD(CURDATE(), INTERVAL 2 YEAR))', { plate, citizenid, 'bestanden' })
    notify(src, 'TÜV bestanden, Plakette fuer 2 Jahre.', 'success')
end, false)
RegisterCommand('lizenzen', function(src)
    local citizenid = cid(src); if not citizenid then return end
    local rows = MySQL.query.await('SELECT * FROM rp_licenses WHERE citizenid = ?', { citizenid }) or {}
    if #rows == 0 then notify(src, 'Keine Lizenzen.') return end
    local parts = {}
    for _, r in ipairs(rows) do parts[#parts + 1] = r.type .. ' (' .. r.points .. ' Punkte)' end
    notify(src, table.concat(parts, ', '))
end, false)
-- Kleidung / Outfits in SQL
RegisterCommand('kleidung', function(src)
    local citizenid = cid(src); if not citizenid then return end
    notify(src, 'Outfits: /outfit kaufen NAME (Alltag 80, Arbeit 120, Sport 95, Anzug 350, Winter 160), /outfit liste')
end, false)
RegisterCommand('outfit', function(src, args)
    local citizenid = cid(src); if not citizenid then return end
    if args[1] == 'liste' then
        local rows = MySQL.query.await('SELECT name FROM rp_outfits WHERE citizenid = ?', { citizenid }) or {}
        local names = {}; for _, r in ipairs(rows) do names[#names + 1] = r.name end
        notify(src, 'Deine Outfits: ' .. (#names > 0 and table.concat(names, ', ') or 'keine'))
    elseif args[1] == 'kaufen' and args[2] then
        for _, o in ipairs(Config.Outfits) do
            if o.name:lower() == args[2]:lower() then
                if removeMoney(citizenid, 'cash', o.price, 'Outfit ' .. o.name) then
                    MySQL.insert.await('INSERT INTO rp_outfits (citizenid, name, data) VALUES (?, ?, ?) ON DUPLICATE KEY UPDATE data = VALUES(data)', { citizenid, o.name, '{}' })
                    notify(src, 'Outfit ' .. o.name .. ' gekauft.', 'success')
                else notify(src, 'Nicht genug Bargeld.', 'error') end
                return
            end
        end
        notify(src, 'Outfit nicht gefunden.', 'error')
    end
end, false)
-- Handy: Nummer, Kontakte, SMS (SQL). Anrufe: eisenach_behoerden
RegisterCommand('handy', function(src)
    local citizenid = cid(src); if not citizenid then return end
    local ch = MySQL.single.await('SELECT * FROM rp_characters WHERE citizenid = ?', { citizenid })
    local unread = MySQL.scalar.await('SELECT COUNT(*) FROM rp_phone_messages WHERE to_citizenid = ? AND read_at IS NULL', { citizenid }) or 0
    local missed = MySQL.scalar.await("SELECT COUNT(*) FROM rp_phone_calls WHERE to_citizenid = ? AND status = 'verpasst'", { citizenid }) or 0
    local active = MySQL.single.await([[SELECT to_number, status FROM rp_phone_calls
        WHERE status IN ('klingelt', 'verbunden') AND (from_citizenid = ? OR to_citizenid = ?)
        ORDER BY id DESC LIMIT 1]], { citizenid, citizenid })
    notify(src, ('Nummer: %s | Ungelesene SMS: %d | Verpasste Anrufe: %d'):format(ch and ch.phone or '-', unread, missed))
    if active then notify(src, 'Aktiver Anruf: ' .. active.to_number .. ' (' .. active.status .. ') - /auflegen', 'warning') end
    notify(src, '/anrufen NUMMER | /annehmen | /ablehnen | /auflegen | /anrufe | /sms ID TEXT | /posteingang | /110 | /112')
end, false)
RegisterCommand('sms', function(src, args)
    local citizenid = cid(src); local target = tonumber(args[1]) or 0; local tc = cid(target)
    table.remove(args, 1); local text = table.concat(args, ' ')
    if not citizenid or not tc or text == '' or #text > 300 then notify(src, '/sms ID TEXT', 'error') return end
    if not cooldown(src, 'sms', 3) then notify(src, 'Bitte kurz warten.', 'warning') return end
    MySQL.insert.await('INSERT INTO rp_phone_messages (from_citizenid, to_citizenid, message) VALUES (?, ?, ?)', { citizenid, tc, text })
    notify(src, 'SMS gesendet.', 'success'); notify(target, 'Neue SMS! /posteingang')
end, false)
RegisterCommand('posteingang', function(src)
    local citizenid = cid(src); if not citizenid then return end
    local rows = MySQL.query.await('SELECT * FROM rp_phone_messages WHERE to_citizenid = ? ORDER BY id DESC LIMIT 5', { citizenid }) or {}
    if #rows == 0 then notify(src, 'Keine SMS.') return end
    for _, r in ipairs(rows) do notify(src, r.from_citizenid .. ': ' .. r.message) end
    MySQL.update.await('UPDATE rp_phone_messages SET read_at = CURRENT_TIMESTAMP WHERE to_citizenid = ?', { citizenid })
end, false)
RegisterCommand('kontakt', function(src, args)
    local citizenid = cid(src); local target = tonumber(args[1]) or 0; local tc = cid(target)
    if not citizenid or not tc then notify(src, '/kontakt ID', 'error') return end
    MySQL.insert.await('INSERT INTO rp_phone_contacts (citizenid, contact_citizenid, name) VALUES (?, ?, ?) ON DUPLICATE KEY UPDATE name = VALUES(name)',
        { citizenid, tc, GetPlayerName(target) or tc })
    notify(src, 'Kontakt gespeichert.', 'success')
end, false)
-- Skills / Zweitjob in SQL
exports('AddSkillXp', function(citizenid, skill, xp)
    MySQL.insert.await('INSERT INTO rp_skills (citizenid, skill, xp) VALUES (?, ?, ?) ON DUPLICATE KEY UPDATE xp = xp + VALUES(xp)', { citizenid, skill, xp })
end)
RegisterCommand('skills', function(src)
    local citizenid = cid(src); if not citizenid then return end
    local parts = {}
    for _, s in ipairs(Config.Skills) do
        local xp = MySQL.scalar.await('SELECT xp FROM rp_skills WHERE citizenid = ? AND skill = ?', { citizenid, s }) or 0
        parts[#parts + 1] = s .. ' Lv.' .. math.min(10, math.floor(xp / 100) + 1) .. ' (' .. xp .. ' XP)'
    end
    notify(src, table.concat(parts, ' | '))
end, false)
RegisterCommand('zweitjob', function(src, args)
    local citizenid = cid(src); if not citizenid then return end
    if not args[1] then
        local ch = MySQL.single.await('SELECT second_job FROM rp_characters WHERE citizenid = ?', { citizenid })
        notify(src, 'Zweitjob: ' .. (ch and ch.second_job or 'keiner') .. '. Setzen: /zweitjob taxi|bus|paket|lieferant|shop|muell')
        return
    end
    local allowed = { taxi = true, bus = true, paket = true, lieferant = true, shop = true, muell = true }
    if not allowed[args[1]] then notify(src, 'Dieser Zweitjob ist nicht erlaubt.', 'error') return end
    MySQL.update.await('UPDATE rp_characters SET second_job = ? WHERE citizenid = ?', { args[1], citizenid })
    notify(src, 'Zweitjob gesetzt: ' .. args[1], 'success')
end, false)
