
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

-- Firmen in SQL
RegisterCommand('firma', function(src, args)
    local citizenid = cid(src); if not citizenid then return end
    if args[1] == 'gruenden' then
        local typ = args[2] or 'handwerk'; table.remove(args, 1); table.remove(args, 1)
        local name = table.concat(args, ' ')
        if name == '' then notify(src, '/firma gruenden TYP NAME (handwerk|transport|gastronomie|reinigung)', 'error') return end
        if not removeMoney(citizenid, 'balance', Config.CompanyFee, 'Firmengruendung') then
            notify(src, 'Gruendungsgebuehr: ' .. euro(Config.CompanyFee), 'error') return
        end
        local id = MySQL.insert.await('INSERT INTO rp_companies (name, type, owner_citizenid) VALUES (?, ?, ?)', { name, typ, citizenid })
        MySQL.insert.await('INSERT INTO rp_company_members (company_id, citizenid, role) VALUES (?, ?, ?)', { id, citizenid, 'Inhaber' })
        notify(src, 'Firma gegruendet: ' .. name .. ' (' .. typ .. ')', 'success')
        log('firma', citizenid, 'Gegruendet: ' .. name)
    elseif args[1] == 'konto' then
        local comp = MySQL.single.await('SELECT * FROM rp_companies WHERE owner_citizenid = ?', { citizenid })
        if comp then notify(src, comp.name .. ' | Firmenkonto: ' .. euro(comp.balance)) else notify(src, 'Keine eigene Firma.') end
    elseif args[1] == 'einstellen' then
        local comp = MySQL.single.await('SELECT * FROM rp_companies WHERE owner_citizenid = ?', { citizenid })
        local tc = cid(tonumber(args[2]) or 0)
        if not comp or not tc then notify(src, '/firma einstellen ID', 'error') return end
        MySQL.insert.await('INSERT IGNORE INTO rp_company_members (company_id, citizenid) VALUES (?, ?)', { comp.id, tc })
        notify(src, 'Mitarbeiter eingestellt.', 'success')
    else
        notify(src, '/firma gruenden TYP NAME | /firma konto | /firma einstellen ID | /auftrag')
    end
end, false)
RegisterCommand('auftrag', function(src, args)
    local citizenid = cid(src); if not citizenid then return end
    if args[1] == 'neu' then
        local reward = tonumber(args[2]) or 0; table.remove(args, 1); table.remove(args, 1)
        if reward <= 0 or reward > 50000 then notify(src, '/auftrag neu BELOHNUNG TEXT', 'error') return end
        if not removeMoney(citizenid, 'balance', reward, 'Auftrag hinterlegt') then notify(src, 'Nicht genug Guthaben.', 'error') return end
        MySQL.insert.await('INSERT INTO rp_job_offers (title, body, salary) VALUES (?, ?, ?)',
            { 'Auftrag von ' .. citizenid, table.concat(args, ' '), reward })
        notify(src, 'Auftrag veroeffentlicht, Belohnung hinterlegt: ' .. euro(reward), 'success')
    else
        local rows = MySQL.query.await('SELECT * FROM rp_job_offers ORDER BY id DESC LIMIT 8') or {}
        notify(src, 'Offene Auftraege/Jobangebote: ' .. #rows)
        for _, r in ipairs(rows) do notify(src, '#' .. r.id .. ' ' .. r.title .. ' - ' .. euro(r.salary or 0) .. ' - ' .. r.body) end
    end
end, false)
-- Pacht in SQL
RegisterCommand('pacht', function(src, args)
    local citizenid = cid(src); if not citizenid then return end
    if not args[1] then
        for _, l in ipairs(Config.Leases) do
            local active = MySQL.single.await('SELECT * FROM rp_leases WHERE business = ? AND active = 1', { l.id })
            notify(src, l.label .. ' - Pacht/Woche ' .. euro(l.rent) .. ' - ' .. (active and 'verpachtet' or 'FREI (/pacht ' .. l.id .. ')'))
        end
        return
    end
    for _, l in ipairs(Config.Leases) do
        if l.id == args[1] then
            local active = MySQL.single.await('SELECT * FROM rp_leases WHERE business = ? AND active = 1', { l.id })
            if active then notify(src, 'Schon verpachtet.', 'error') return end
            if not removeMoney(citizenid, 'balance', l.rent, 'Pacht ' .. l.label) then notify(src, 'Pacht: ' .. euro(l.rent), 'error') return end
            MySQL.insert.await('INSERT INTO rp_leases (business, tenant_citizenid, weekly_rent) VALUES (?, ?, ?)', { l.id, citizenid, l.rent })
            notify(src, l.label .. ' gepachtet! Umsatzanteil 70%.', 'success')
            return
        end
    end
    notify(src, 'Betrieb nicht gefunden.', 'error')
end, false)
-- Marktplatz + Kleinanzeigen + News (SQL)
RegisterCommand('marktplatz', function(src, args)
    local citizenid = cid(src); if not citizenid then return end
    if args[1] == 'verkaufen' then
        local item = args[2] or ''; local price = tonumber(args[3]) or 0
        local inv = MySQL.single.await('SELECT * FROM rp_inventory_extra WHERE citizenid = ? AND item = ? AND amount > 0', { citizenid, item })
        if not inv or price <= 0 then notify(src, '/marktplatz verkaufen ITEM PREIS (Item muss im Inventar sein)', 'error') return end
        MySQL.update.await('UPDATE rp_inventory_extra SET amount = amount - 1 WHERE id = ?', { inv.id })
        MySQL.insert.await('INSERT INTO rp_market_listings (seller_citizenid, item, label, price) VALUES (?, ?, ?, ?)', { citizenid, item, item, price })
        notify(src, 'Angebot eingestellt: ' .. item .. ' fuer ' .. euro(price), 'success')
    elseif args[1] == 'kaufen' then
        local listing = MySQL.single.await("SELECT * FROM rp_market_listings WHERE id = ? AND status = 'offen'", { tonumber(args[2]) or 0 })
        if not listing then notify(src, 'Angebot nicht gefunden.', 'error') return end
        if not removeMoney(citizenid, 'balance', tonumber(listing.price), 'Marktplatz-Kauf') then notify(src, 'Nicht genug Guthaben.', 'error') return end
        MySQL.update.await("UPDATE rp_market_listings SET status = 'verkauft' WHERE id = ?", { listing.id })
        addMoney(listing.seller_citizenid, 'balance', tonumber(listing.price), 'Marktplatz-Verkauf')
        MySQL.insert.await('INSERT INTO rp_inventory_extra (citizenid, item, amount) VALUES (?, ?, 1) ON DUPLICATE KEY UPDATE amount = amount + 1', { citizenid, listing.item })
        notify(src, 'Gekauft: ' .. listing.label, 'success')
    else
        local rows = MySQL.query.await("SELECT * FROM rp_market_listings WHERE status = 'offen' ORDER BY id DESC LIMIT 10") or {}
        notify(src, 'Marktplatz-Angebote: ' .. #rows .. '. Kaufen: /marktplatz kaufen ID')
        for _, r in ipairs(rows) do notify(src, '#' .. r.id .. ' ' .. r.label .. ' - ' .. euro(r.price)) end
    end
end, false)
RegisterCommand('kleinanzeige', function(src, args)
    local citizenid = cid(src); local text = table.concat(args, ' ')
    if not citizenid or text == '' then notify(src, '/kleinanzeige TEXT', 'error') return end
    if not cooldown(src, 'anzeige', 120) then notify(src, 'Bitte kurz warten.', 'warning') return end
    MySQL.insert.await('INSERT INTO rp_classifieds (citizenid, title, body) VALUES (?, ?, ?)', { citizenid, text:sub(1, 60), text })
    notify(src, 'Kleinanzeige veroeffentlicht.', 'success')
end, false)
RegisterCommand('kleinanzeigen', function(src)
    local rows = MySQL.query.await('SELECT * FROM rp_classifieds ORDER BY id DESC LIMIT 8') or {}
    notify(src, 'Kleinanzeigen: ' .. #rows)
    for _, r in ipairs(rows) do notify(src, r.body) end
end, false)
RegisterCommand('news', function(src, args)
    local p = player(src); local job = p and p.PlayerData.job and p.PlayerData.job.name
    if args[1] == 'neu' then
        if job ~= 'presse' and not IsPlayerAceAllowed(src, 'eisenach.admin') then notify(src, 'Nur Presse/Admin.', 'error') return end
        table.remove(args, 1)
        MySQL.insert.await('INSERT INTO rp_news (author_citizenid, title, body) VALUES (?, ?, ?)',
            { cid(src), table.concat(args, ' '):sub(1, 80), table.concat(args, ' ') })
        TriggerClientEvent('ox_lib:notify', -1, { title = 'Eisenach News', description = table.concat(args, ' '), type = 'inform' })
    else
        local rows = MySQL.query.await('SELECT * FROM rp_news ORDER BY id DESC LIMIT 5') or {}
        if #rows == 0 then notify(src, 'Keine Stadtnews.') end
        for _, r in ipairs(rows) do notify(src, r.title) end
    end
end, false)
-- Gastronomie
RegisterCommand('speisekarte', function(src)
    for i, d in ipairs(Config.Restaurant.dishes) do
        notify(src, i .. '. ' .. d.name .. ' - ' .. euro(d.price) .. ' (/bestellen ' .. i .. ')')
    end
end, false)
RegisterCommand('bestellen', function(src, args)
    local citizenid = cid(src); local dish = Config.Restaurant.dishes[tonumber(args[1]) or 0]
    if not citizenid or not dish then notify(src, '/bestellen NUMMER (siehe /speisekarte)', 'error') return end
    if not removeMoney(citizenid, 'cash', dish.price, 'Restaurant ' .. dish.name) then notify(src, 'Nicht genug Bargeld.', 'error') return end
    MySQL.insert.await('INSERT INTO rp_restaurant_orders (citizenid, dish, price) VALUES (?, ?, ?)', { citizenid, dish.name, dish.price })
    MySQL.update.await('UPDATE rp_needs SET hunger = LEAST(100, hunger + 60) WHERE citizenid = ?', { citizenid })
    notify(src, dish.name .. ' serviert. Guten Appetit!', 'success')
end, false)
RegisterCommand('trinkgeld', function(src, args)
    local citizenid = cid(src); local target = tonumber(args[1]) or 0; local amount = tonumber(args[2]) or 0
    local tc = cid(target)
    if citizenid and tc and amount > 0 and amount <= 500 and removeMoney(citizenid, 'cash', amount, 'Trinkgeld') then
        addMoney(tc, 'cash', amount, 'Trinkgeld'); notify(src, 'Trinkgeld gegeben.', 'success'); notify(target, 'Trinkgeld erhalten: ' .. euro(amount), 'success')
    else notify(src, '/trinkgeld ID BETRAG', 'error') end
end, false)
-- Weihnachtsmarkt (Items/Bestand in SQL)
RegisterCommand('weihnachtsmarkt', function(src)
    if not Config.ChristmasMarket.enabled then notify(src, 'Weihnachtsmarkt ist geschlossen.') return end
    local hour = tonumber(os.date('%H'))
    if hour < Config.ChristmasMarket.openHour or hour >= Config.ChristmasMarket.closeHour then
        notify(src, 'Geoeffnet ' .. Config.ChristmasMarket.openHour .. '-' .. Config.ChristmasMarket.closeHour .. ' Uhr.', 'warning') return
    end
    local items = MySQL.query.await("SELECT * FROM rp_shop_items WHERE shop = 'weihnachtsmarkt'") or {}
    for _, it in ipairs(items) do notify(src, it.label .. ' - ' .. euro(it.price) .. ' (/marktstand ' .. it.item .. ')') end
end, false)
RegisterCommand('marktstand', function(src, args)
    local citizenid = cid(src); if not citizenid then return end
    local row = MySQL.single.await("SELECT * FROM rp_shop_items WHERE shop = 'weihnachtsmarkt' AND item = ?", { args[1] or '' })
    if not row or row.stock <= 0 then notify(src, 'Nicht vorraetig.', 'error') return end
    if not removeMoney(citizenid, 'cash', tonumber(row.price), 'Weihnachtsmarkt ' .. row.label) then notify(src, 'Nicht genug Bargeld.', 'error') return end
    MySQL.update.await('UPDATE rp_shop_items SET stock = stock - 1 WHERE id = ?', { row.id })
    MySQL.insert.await('INSERT INTO rp_inventory_extra (citizenid, item, amount) VALUES (?, ?, 1) ON DUPLICATE KEY UPDATE amount = amount + 1', { citizenid, row.item })
    notify(src, row.label .. ' gekauft. Frohe Weihnachten!', 'success')
end, false)
-- Tagesaufgaben / Erfolge (SQL)
RegisterCommand('tagesaufgaben', function(src)
    local citizenid = cid(src); if not citizenid then return end
    local tasks = { { 'arbeit', '3 Arbeitsaufgaben erledigen', 3, 100 }, { 'stadt', 'Eisenach erkunden (5 Orte)', 5, 60 }, { 'hilfe', 'Einem Spieler helfen', 1, 50 } }
    for _, t in ipairs(tasks) do
        MySQL.insert.await('INSERT IGNORE INTO rp_daily_tasks (citizenid, task, goal, reward, task_date) VALUES (?, ?, ?, ?, CURDATE())',
            { citizenid, t[2], t[3], t[4] })
    end
    local rows = MySQL.query.await('SELECT * FROM rp_daily_tasks WHERE citizenid = ? AND task_date = CURDATE()', { citizenid }) or {}
    for _, r in ipairs(rows) do
        notify(src, r.task .. ': ' .. r.progress .. '/' .. r.goal .. ' - Belohnung ' .. euro(r.reward) .. (r.done_at and ' (fertig)' or ''))
    end
end, false)
RegisterCommand('erfolge', function(src)
    local citizenid = cid(src); if not citizenid then return end
    local rows = MySQL.query.await('SELECT * FROM rp_achievements WHERE citizenid = ?', { citizenid }) or {}
    notify(src, 'Erfolge: ' .. #rows)
    for _, r in ipairs(rows) do notify(src, '- ' .. r.achievement) end
end, false)
-- Haustiere (SQL)
RegisterCommand('haustier', function(src, args)
    local citizenid = cid(src); if not citizenid then return end
    if args[1] == 'kaufen' then
        local typ = args[2] == 'katze' and 'katze' or 'hund'
        local name = args[3] or (typ == 'hund' and 'Bello' or 'Minka')
        local price = typ == 'hund' and Config.PetShop.dog or Config.PetShop.cat
        if not removeMoney(citizenid, 'balance', price, 'Haustier ' .. typ) then notify(src, 'Preis: ' .. euro(price), 'error') return end
        MySQL.insert.await('INSERT INTO rp_pets (citizenid, type, name) VALUES (?, ?, ?)', { citizenid, typ, name })
        notify(src, 'Dein ' .. typ .. ' ' .. name .. ' zieht bei dir ein!', 'success')
    elseif args[1] == 'fuettern' then
        MySQL.update.await('UPDATE rp_pets SET hunger = 100 WHERE citizenid = ?', { citizenid })
        notify(src, 'Haustier gefuettert.', 'success')
    else
        local rows = MySQL.query.await('SELECT * FROM rp_pets WHERE citizenid = ?', { citizenid }) or {}
        notify(src, 'Deine Haustiere: ' .. #rows .. '. /haustier kaufen hund|katze NAME, /haustier fuettern')
        for _, r in ipairs(rows) do notify(src, r.type .. ' ' .. r.name .. ' (Hunger ' .. r.hunger .. ')') end
    end
end, false)
-- Crafting (Rezepte + Material in SQL)
RegisterCommand('crafting', function(src, args)
    local citizenid = cid(src); if not citizenid then return end
    if not args[1] then
        local rows = MySQL.query.await('SELECT * FROM rp_crafting_recipes') or {}
        for _, r in ipairs(rows) do notify(src, r.result_item .. ' - ' .. r.label .. ' (Material: ' .. r.ingredients .. ')') end
        notify(src, 'Herstellen: /crafting ITEM (an der Werkbank)')
        return
    end
    if not near(src, Config.Workbench.x, Config.Workbench.y, Config.Workbench.z, 8.0) then notify(src, 'Du musst an der Werkbank sein.', 'error') return end
    local recipe = MySQL.single.await('SELECT * FROM rp_crafting_recipes WHERE result_item = ?', { args[1] })
    if not recipe then notify(src, 'Rezept nicht gefunden.', 'error') return end
    for part in recipe.ingredients:gmatch('[^,]+') do
        local item, amount = part:match('([^:]+):(%d+)')
        local inv = MySQL.single.await('SELECT amount FROM rp_inventory_extra WHERE citizenid = ? AND item = ?', { citizenid, item })
        if not inv or inv.amount < tonumber(amount) then notify(src, 'Material fehlt: ' .. item .. ' x' .. amount, 'error') return end
    end
    for part in recipe.ingredients:gmatch('[^,]+') do
        local item, amount = part:match('([^:]+):(%d+)')
        MySQL.update.await('UPDATE rp_inventory_extra SET amount = amount - ? WHERE citizenid = ? AND item = ?', { tonumber(amount), citizenid, item })
    end
    MySQL.insert.await('INSERT INTO rp_inventory_extra (citizenid, item, amount) VALUES (?, ?, 1) ON DUPLICATE KEY UPDATE amount = amount + 1', { citizenid, recipe.result_item })
    notify(src, recipe.label .. ' hergestellt!', 'success')
end, false)
-- Apps-Uebersicht
RegisterCommand('apps', function(src)
    notify(src, 'Handy-Apps: Bank (/konto), Kleinanzeigen (/kleinanzeigen), Stadtnews (/news), Jobangebote (/auftrag), Marktplatz (/marktplatz), Wetter (/wetter)')
end, false)
RegisterCommand('wetter', function(src)
    notify(src, 'Wetter Eisenach: wechselhaft, 8 Grad. Wartburg-Blick heute klar.')
end, false)
