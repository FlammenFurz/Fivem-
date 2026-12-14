-- Spieldaten aus SQL (eisenach_db-Cache), Reload per /dbreload
CreateThread(function() while not exports.eisenach_db:IsReady() do Wait(100) end Config = exports.eisenach_db:GetConfig('eisenach_wirtschaft') end)
AddEventHandler('eisenach_db:reloaded', function() Config = exports.eisenach_db:GetConfig('eisenach_wirtschaft') end)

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
        if reward <= 0 or reward > (Config.JobOfferRewardMax or 50000) then notify(src, '/auftrag neu BELOHNUNG TEXT', 'error') return end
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
            local ok = pcall(function()
                return MySQL.insert.await('INSERT INTO rp_leases (business, tenant_citizenid, weekly_rent) VALUES (?, ?, ?)', { l.id, citizenid, l.rent })
            end)
            if not ok then
                addMoney(citizenid, 'balance', l.rent, 'Rueckerstattung Pacht')
                notify(src, 'Betrieb wurde gerade verpachtet, Pacht zurueckgegeben.', 'error') return
            end
            notify(src, l.label .. ' gepachtet! Umsatzanteil 70%.', 'success')
            return
        end
    end
    notify(src, 'Betrieb nicht gefunden.', 'error')
end, false)
-- Marktplatz + Kleinanzeigen + News (SQL)
RegisterCommand('marktplatz', function(src, args)
    local citizenid = cid(src); if not citizenid then return end
    if args[1] == 'verkaufen' or args[1] == 'kaufen' then
        if not cooldown(src, 'marktplatz', 2) then notify(src, 'Bitte kurz warten.', 'warning') return end
    end
    if args[1] == 'verkaufen' then
        local item = args[2] or ''; local price = tonumber(args[3]) or 0
        local inv = MySQL.single.await('SELECT * FROM rp_inventory_extra WHERE citizenid = ? AND item = ? AND amount > 0', { citizenid, item })
        if not inv or price <= 0 then notify(src, '/marktplatz verkaufen ITEM PREIS (Item muss im Inventar sein)', 'error') return end
        local changedInv = MySQL.update.await('UPDATE rp_inventory_extra SET amount = amount - 1 WHERE id = ? AND amount > 0', { inv.id })
        if not changedInv or changedInv == 0 then notify(src, 'Item nicht mehr vorhanden.', 'error') return end
        MySQL.insert.await('INSERT INTO rp_market_listings (seller_citizenid, item, label, price) VALUES (?, ?, ?, ?)', { citizenid, item, item, price })
        notify(src, 'Angebot eingestellt: ' .. item .. ' fuer ' .. euro(price), 'success')
    elseif args[1] == 'kaufen' then
        local listing = MySQL.single.await("SELECT * FROM rp_market_listings WHERE id = ? AND status = 'offen'", { tonumber(args[2]) or 0 })
        if not listing then notify(src, 'Angebot nicht gefunden.', 'error') return end
        if listing.seller_citizenid == citizenid then notify(src, 'Eigenes Angebot kannst du nicht kaufen.', 'error') return end
        local claimed = MySQL.update.await("UPDATE rp_market_listings SET status = 'verkauft' WHERE id = ? AND status = 'offen'", { listing.id })
        if not claimed or claimed == 0 then notify(src, 'Angebot wurde gerade verkauft.', 'error') return end
        if not removeMoney(citizenid, 'balance', tonumber(listing.price), 'Marktplatz-Kauf') then
            MySQL.update.await("UPDATE rp_market_listings SET status = 'offen' WHERE id = ?", { listing.id })
            notify(src, 'Nicht genug Guthaben.', 'error') return
        end
        local ok = MySQL.transaction.await({
            { query = 'INSERT INTO rp_inventory_extra (citizenid, item, amount) VALUES (?, ?, 1) ON DUPLICATE KEY UPDATE amount = amount + 1',
              values = { citizenid, listing.item } },
            { query = 'INSERT INTO rp_logs (category, citizenid, message) VALUES (?, ?, ?)',
              values = { 'marktplatz', citizenid, 'Kauf Listing ' .. listing.id } },
        })
        if not ok then
            addMoney(citizenid, 'balance', tonumber(listing.price), 'Rueckerstattung Marktplatz')
            MySQL.update.await("UPDATE rp_market_listings SET status = 'offen' WHERE id = ?", { listing.id })
            notify(src, 'Kauf fehlgeschlagen, Geld zurueckgegeben.', 'error') return
        end
        addMoney(listing.seller_citizenid, 'balance', tonumber(listing.price), 'Marktplatz-Verkauf')
        pcall(function() exports.eisenach_wirtschaft:AddDailyProgress(listing.seller_citizenid, 'verkauf', 1) end)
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
    if citizenid and tc and amount > 0 and amount <= (Config.TipMax or 500) and removeMoney(citizenid, 'cash', amount, 'Trinkgeld') then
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
    local items = MySQL.query.await("SELECT s.*, i.label AS item_label, i.image FROM rp_shop_items s JOIN rp_items i ON i.item_key = s.item WHERE s.shop = 'weihnachtsmarkt'") or {}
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
-- Tagesaufgaben / Erfolge (SQL, Definitionen in rp_daily_task_defs)
local function ensureDailyTasks(citizenid)
    local defs = MySQL.query.await('SELECT * FROM rp_daily_task_defs WHERE active = 1 ORDER BY task_key') or {}
    for _, def in ipairs(defs) do
        MySQL.insert.await([[INSERT IGNORE INTO rp_daily_tasks
            (citizenid, task_key, task, goal, reward, task_date) VALUES (?, ?, ?, ?, ?, CURDATE())]],
            { citizenid, def.task_key, def.label, def.goal, def.reward })
    end
    return defs
end
local function awardAchievement(citizenid, achievement, points)
    if not citizenid or not achievement then return false end
    local id = MySQL.insert.await([[INSERT IGNORE INTO rp_achievements (citizenid, achievement, points)
        VALUES (?, ?, ?)]], { citizenid, achievement, points or 10 })
    return id ~= nil and id ~= 0
end
exports('AwardAchievement', awardAchievement)
exports('AddDailyProgress', function(citizenid, taskKey, amount)
    amount = math.max(1, math.min(math.floor(tonumber(amount) or 1), 10))
    ensureDailyTasks(citizenid)
    local row = MySQL.single.await([[SELECT t.*, d.achievement FROM rp_daily_tasks t
        LEFT JOIN rp_daily_task_defs d ON d.task_key = t.task_key
        WHERE t.citizenid = ? AND t.task_key = ? AND t.task_date = CURDATE()]], { citizenid, taskKey })
    if not row or row.done_at then return false end
    local progress = math.min(tonumber(row.goal) or 1, (tonumber(row.progress) or 0) + amount)
    local done = progress >= (tonumber(row.goal) or 1)
    MySQL.update.await([[UPDATE rp_daily_tasks SET progress = ?,
        done_at = IF(? = 1, CURRENT_TIMESTAMP, done_at) WHERE id = ?]],
        { progress, done and 1 or 0, row.id })
    if done and row.achievement then awardAchievement(citizenid, row.achievement, 10) end
    return done
end)
RegisterCommand('tagesaufgaben', function(src, args)
    local citizenid = cid(src); if not citizenid then return end
    ensureDailyTasks(citizenid)
    if args[1] == 'abholen' then
        if not cooldown(src, 'tagesaufgaben_abholen', 5) then notify(src, 'Bitte kurz warten.', 'warning') return end
        local rows = MySQL.query.await([[SELECT * FROM rp_daily_tasks
            WHERE citizenid = ? AND task_date = CURDATE() AND done_at IS NOT NULL AND claimed_at IS NULL]], { citizenid }) or {}
        local total = 0
        for _, row in ipairs(rows) do
            local claimed = MySQL.update.await([[UPDATE rp_daily_tasks SET claimed_at = CURRENT_TIMESTAMP
                WHERE id = ? AND done_at IS NOT NULL AND claimed_at IS NULL]], { row.id })
            if claimed and claimed > 0 then
                if addMoney(citizenid, 'balance', tonumber(row.reward), 'Tagesaufgabe ' .. (row.task_key or row.task)) then
                    total = total + tonumber(row.reward)
                else
                    MySQL.update.await('UPDATE rp_daily_tasks SET claimed_at = NULL WHERE id = ?', { row.id })
                end
            end
        end
        notify(src, total > 0 and ('Belohnungen abgeholt: ' .. euro(total)) or 'Keine fertigen Belohnungen offen.',
            total > 0 and 'success' or 'inform')
        return
    end
    local rows = MySQL.query.await('SELECT * FROM rp_daily_tasks WHERE citizenid = ? AND task_date = CURDATE() ORDER BY task_key', { citizenid }) or {}
    for _, r in ipairs(rows) do
        local state = r.claimed_at and 'abgeholt' or (r.done_at and 'fertig - /tagesaufgaben abholen' or 'offen')
        notify(src, r.task .. ': ' .. r.progress .. '/' .. r.goal .. ' - Belohnung ' .. euro(r.reward) .. ' (' .. state .. ')')
    end
end, false)
RegisterCommand('erfolge', function(src)
    local citizenid = cid(src); if not citizenid then return end
    local rows = MySQL.query.await('SELECT * FROM rp_achievements WHERE citizenid = ? ORDER BY created_at', { citizenid }) or {}
    local points = tonumber(MySQL.scalar.await('SELECT COALESCE(SUM(points),0) FROM rp_achievements WHERE citizenid = ?', { citizenid })) or 0
    notify(src, 'Erfolge: ' .. #rows .. ' | Punkte: ' .. points)
    for _, r in ipairs(rows) do notify(src, '- ' .. r.achievement .. ' (' .. (r.points or 10) .. ' Punkte)') end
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
        local rows = MySQL.query.await('SELECT r.*, i.label AS item_label, i.image FROM rp_crafting_recipes r JOIN rp_items i ON i.item_key = r.result_item') or {}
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
    local taken = {}
    for part in recipe.ingredients:gmatch('[^,]+') do
        local item, amount = part:match('([^:]+):(%d+)')
        amount = tonumber(amount)
        local changed = MySQL.update.await('UPDATE rp_inventory_extra SET amount = amount - ? WHERE citizenid = ? AND item = ? AND amount >= ?',
            { amount, citizenid, item, amount })
        if not changed or changed == 0 then
            for _, back in ipairs(taken) do
                MySQL.update.await('UPDATE rp_inventory_extra SET amount = amount + ? WHERE citizenid = ? AND item = ?', { back.amount, citizenid, back.item })
            end
            notify(src, 'Material nicht mehr ausreichend: ' .. item, 'error') return
        end
        taken[#taken + 1] = { item = item, amount = amount }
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

-- ---------------------------------------------------------------------------
-- v2: Firmen-Lieferkette (Grosshandel, Bestellung, Lager, Verkauf, Ledger)
-- ---------------------------------------------------------------------------
local function companyFor(citizenid)
    return MySQL.single.await([[SELECT c.*, m.role FROM rp_companies c
        JOIN rp_company_members m ON m.company_id = c.id
        WHERE m.citizenid = ? ORDER BY c.id LIMIT 1]], { citizenid })
end
local function canManageCompany(company)
    return company and (company.role == 'Inhaber' or company.role == 'Geschaeftsfuehrer')
end

RegisterCommand('lieferkette', function(src, args)
    local citizenid = cid(src); if not citizenid then return end
    local action = args[1] or 'hilfe'
    if action == 'katalog' then
        local rows = MySQL.query.await('SELECT s.*, i.label AS item_label, i.image, i.price AS item_price FROM rp_supply_catalog s JOIN rp_items i ON i.item_key = s.item WHERE s.active = 1 ORDER BY s.item') or {}
        notify(src, 'Grosshandel (Einkauf -> empfohlener Verkauf):')
        for _, row in ipairs(rows) do
            notify(src, row.item .. ' - ' .. row.label .. ' - ' .. euro(row.wholesale_price) .. ' -> ' .. euro(row.recommended_price))
        end
        notify(src, '/lieferkette bestellen ITEM ANZAHL')
        return
    end
    local company = companyFor(citizenid)
    if not company then notify(src, 'Du bist in keiner Firma. /firma erstellen NAME', 'error') return end
    if action == 'bestellen' then
        if not canManageCompany(company) then notify(src, 'Nur Inhaber/Geschaeftsfuehrer duerfen bestellen.', 'error') return end
        if not cooldown(src, 'lieferung_bestellen', 30) then notify(src, 'Bitte kurz warten.', 'warning') return end
        local item, amount = args[2] or '', math.floor(tonumber(args[3]) or 0)
        local supply = MySQL.single.await('SELECT * FROM rp_supply_catalog WHERE item = ? AND active = 1', { item })
        if not supply or amount < 1 or amount > Config.SupplyMaxAmount then
            notify(src, '/lieferkette bestellen ITEM ANZAHL (1-' .. Config.SupplyMaxAmount .. ')', 'error') return
        end
        local total = math.floor(tonumber(supply.wholesale_price) * amount * 100) / 100
        local debited = MySQL.update.await('UPDATE rp_companies SET balance = balance - ? WHERE id = ? AND balance >= ?',
            { total, company.id, total })
        if not debited or debited == 0 then notify(src, 'Firmenkonto braucht ' .. euro(total), 'error') return end
        local eta = os.date('%Y-%m-%d %H:%M:%S', os.time() + Config.SupplyDeliveryMinutes * 60)
        local ok = MySQL.transaction.await({
            { query = [[INSERT INTO rp_company_supply_orders
                (company_id, item, amount, unit_price, total_price, ordered_by, eta_at) VALUES (?, ?, ?, ?, ?, ?, ?)]],
              values = { company.id, item, amount, supply.wholesale_price, total, citizenid, eta } },
            { query = [[INSERT INTO rp_company_transactions (company_id, citizenid, type, amount, reason)
                VALUES (?, ?, 'lieferung', ?, ?)]],
              values = { company.id, citizenid, -total, 'Grosshandel ' .. item .. ' x' .. amount } },
        })
        if not ok then
            MySQL.update.await('UPDATE rp_companies SET balance = balance + ? WHERE id = ?', { total, company.id })
            notify(src, 'Bestellung fehlgeschlagen, Firmenkonto erstattet.', 'error') return
        end
        notify(src, ('Bestellt: %s x%d fuer %s. Lieferung ab %s mit /lieferkette abholen'):format(item, amount, euro(total), eta), 'success')
    elseif action == 'bestellungen' then
        local rows = MySQL.query.await([[SELECT * FROM rp_company_supply_orders
            WHERE company_id = ? ORDER BY id DESC LIMIT 10]], { company.id }) or {}
        notify(src, 'Lieferungen von ' .. company.name .. ':')
        for _, row in ipairs(rows) do
            notify(src, '#' .. row.id .. ' ' .. row.item .. ' x' .. row.amount .. ' - ' .. row.status .. ' - ETA ' .. tostring(row.eta_at))
        end
    elseif action == 'abholen' then
        if not cooldown(src, 'lieferung_abholen', 5) then notify(src, 'Bitte kurz warten.', 'warning') return end
        local order = MySQL.single.await([[SELECT o.*, s.recommended_price FROM rp_company_supply_orders o
            JOIN rp_supply_catalog s ON s.item = o.item
            WHERE o.company_id = ? AND o.status = 'bestellt' AND o.eta_at <= NOW()
            ORDER BY o.eta_at LIMIT 1]], { company.id })
        if not order then notify(src, 'Keine faellige Lieferung. /lieferkette bestellungen', 'warning') return end
        local claimed = MySQL.update.await([[UPDATE rp_company_supply_orders
            SET status = 'geliefert', delivered_by = ?, delivered_at = CURRENT_TIMESTAMP
            WHERE id = ? AND company_id = ? AND status = 'bestellt' AND eta_at <= NOW()]],
            { citizenid, order.id, company.id })
        if not claimed or claimed == 0 then notify(src, 'Lieferung wurde gerade abgeholt.', 'warning') return end
        local ok = MySQL.transaction.await({
            { query = [[INSERT INTO rp_company_stock (company_id, item, amount, sell_price, reorder_level)
                VALUES (?, ?, ?, ?, 10) ON DUPLICATE KEY UPDATE amount = amount + VALUES(amount)]],
              values = { company.id, order.item, order.amount, order.recommended_price } },
            { query = [[INSERT INTO rp_company_transactions (company_id, citizenid, type, amount, reason)
                VALUES (?, ?, 'lager', 0, ?)]],
              values = { company.id, citizenid, 'Lieferung #' .. order.id .. ' ins Lager' } },
        })
        if not ok then
            MySQL.update.await("UPDATE rp_company_supply_orders SET status = 'bestellt', delivered_by = NULL, delivered_at = NULL WHERE id = ?", { order.id })
            notify(src, 'Einlagern fehlgeschlagen, Lieferung bleibt offen.', 'error') return
        end
        notify(src, 'Lieferung ins Firmenlager: ' .. order.item .. ' x' .. order.amount, 'success')
        exports.eisenach_wirtschaft:AddDailyProgress(citizenid, 'lieferung', 1)
    elseif action == 'lager' then
        local rows = MySQL.query.await('SELECT * FROM rp_company_stock WHERE company_id = ? ORDER BY item', { company.id }) or {}
        notify(src, 'Firmenlager ' .. company.name .. ' | Konto ' .. euro(company.balance))
        if #rows == 0 then notify(src, 'Lager leer. /lieferkette katalog') end
        for _, row in ipairs(rows) do
            local hint = (tonumber(row.amount) or 0) <= (tonumber(row.reorder_level) or 10) and ' (Nachschub noetig)' or ''
            notify(src, row.item .. ' x' .. row.amount .. ' - Preis ' .. euro(row.sell_price) .. hint)
        end
    elseif action == 'preis' then
        if not canManageCompany(company) then notify(src, 'Nur Inhaber/Geschaeftsfuehrer duerfen Preise setzen.', 'error') return end
        local item, price = args[2] or '', tonumber(args[3]) or 0
        if price <= 0 or price > (Config.CompanyPriceMax or 100000) then notify(src, '/lieferkette preis ITEM PREIS', 'error') return end
        local changed = MySQL.update.await('UPDATE rp_company_stock SET sell_price = ? WHERE company_id = ? AND item = ?',
            { price, company.id, item })
        notify(src, changed and changed > 0 and ('Preis gesetzt: ' .. item .. ' ' .. euro(price)) or 'Item nicht im Lager.',
            changed and changed > 0 and 'success' or 'error')
    elseif action == 'verkaufen' then
        if not cooldown(src, 'firma_verkaufen', Config.CompanySaleCooldownSec) then
            notify(src, 'Kunden brauchen Zeit. Bitte kurz warten.', 'warning') return
        end
        local item, amount = args[2] or '', math.floor(tonumber(args[3]) or 0)
        if amount < 1 or amount > 50 then notify(src, '/lieferkette verkaufen ITEM ANZAHL (1-50)', 'error') return end
        local stock = MySQL.single.await('SELECT * FROM rp_company_stock WHERE company_id = ? AND item = ?', { company.id, item })
        if not stock then notify(src, 'Item nicht im Firmenlager.', 'error') return end
        local changed = MySQL.update.await('UPDATE rp_company_stock SET amount = amount - ? WHERE company_id = ? AND item = ? AND amount >= ?',
            { amount, company.id, item, amount })
        if not changed or changed == 0 then notify(src, 'Nicht genug Lagerbestand.', 'error') return end
        local revenue = math.floor(tonumber(stock.sell_price) * amount * Config.CompanyNpcSalePercent) / 100
        local ok = MySQL.transaction.await({
            { query = 'UPDATE rp_companies SET balance = balance + ? WHERE id = ?', values = { revenue, company.id } },
            { query = [[INSERT INTO rp_company_transactions (company_id, citizenid, type, amount, reason)
                VALUES (?, ?, 'verkauf', ?, ?)]],
              values = { company.id, citizenid, revenue, 'Verkauf ' .. item .. ' x' .. amount } },
        })
        if not ok then
            MySQL.update.await('UPDATE rp_company_stock SET amount = amount + ? WHERE company_id = ? AND item = ?', { amount, company.id, item })
            notify(src, 'Verkauf fehlgeschlagen, Bestand zurueckgegeben.', 'error') return
        end
        notify(src, ('Verkauft: %s x%d, Firmenkonto +%s'):format(item, amount, euro(revenue)), 'success')
        exports.eisenach_wirtschaft:AddDailyProgress(citizenid, 'verkauf', 1)
    elseif action == 'buchungen' then
        local rows = MySQL.query.await('SELECT * FROM rp_company_transactions WHERE company_id = ? ORDER BY id DESC LIMIT 10', { company.id }) or {}
        notify(src, 'Letzte Firmenbuchungen:')
        for _, row in ipairs(rows) do notify(src, row.type .. ' ' .. euro(row.amount) .. ' - ' .. row.reason) end
    else
        notify(src, '/lieferkette katalog | bestellen ITEM ANZAHL | bestellungen | abholen | lager | preis ITEM PREIS | verkaufen ITEM ANZAHL | buchungen')
    end
end, false)
