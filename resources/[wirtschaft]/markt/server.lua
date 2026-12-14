-- Eisenach RP v10 Struktur: eigener Ordner, alles SQL, 100%% Selfmade.
-- Spieldaten aus SQL (datenbank-Cache), Reload per /dbreload
CreateThread(function() while not exports.datenbank:IsReady() do Wait(100) end Config = exports.datenbank:GetConfig('jobcenter') end)
AddEventHandler('datenbank:reloaded', function() Config = exports.datenbank:GetConfig('jobcenter') end)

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

local function jobOf(src)
    local p = player(src)
    if p and p.PlayerData.job then return p.PlayerData.job.name, (p.PlayerData.job.grade and p.PlayerData.job.grade.level) or 0 end
    local citizenid = cid(src)
    local ch = citizenid and MySQL.single.await('SELECT job, job_grade FROM rp_characters WHERE citizenid = ?', { citizenid })
    return ch and ch.job or 'arbeitslos', ch and ch.job_grade or 0
end
local function setJob(src, job, grade, actorCitizenid, historyAction)
    local citizenid = cid(src); if not citizenid then return false end
    local before = MySQL.single.await('SELECT job FROM rp_characters WHERE citizenid = ?', { citizenid })
    MySQL.update.await('UPDATE rp_characters SET job = ?, job_grade = ? WHERE citizenid = ?', { job, grade, citizenid })
    MySQL.insert.await('INSERT INTO rp_player_jobs (citizenid, job, grade) VALUES (?, ?, ?) ON DUPLICATE KEY UPDATE grade = VALUES(grade)', { citizenid, job, grade })
    if before and before.job ~= job then
        MySQL.update.await('UPDATE rp_player_jobs SET on_duty = 0 WHERE citizenid = ?', { citizenid })
        pcall(function() exports.qbx_core:SetJobDuty(src, false) end)
    end
    pcall(function() exports.qbx_core:SetJob(src, job, grade) end)
    if historyAction then
        local row = MySQL.single.await('SELECT join_type FROM rp_jobs WHERE name = ?', { job })
        if row and row.join_type == 'fraktion' then pcall(function()
            MySQL.insert.await('INSERT INTO rp_faction_history (citizenid, job, action, actor_citizenid, note) VALUES (?, ?, ?, ?, ?)',
                { citizenid, job, historyAction, actorCitizenid, 'Rangstufe ' .. tostring(grade) })
        end) end
    end
    return true
end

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
        pcall(function() exports.firmen:AddDailyProgress(listing.seller_citizenid, 'verkauf', 1) end)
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
