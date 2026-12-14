-- Eisenach RP v13 Mining-Job: fiktiver Wartburg-Coin, NUR Spielgeld.
-- Kein echtes Bitcoin/Krypto, kein Mining auf Spieler-PCs, keine Auszahlung.
-- Alles SQL, serverseitig geprueft, 100% Selfmade.
local function cid(src)
    local ok, p = pcall(function() return exports.qbx_core:GetPlayer(src) end)
    if ok and p and p.PlayerData then return p.PlayerData.citizenid end
    return nil
end
local function notify(src, msg, typ)
    TriggerClientEvent('ox_lib:notify', src, { title = 'Mining Eisenach', description = msg, type = typ or 'inform' })
end
local function setting(key, fallback)
    local ok, v = pcall(function() return exports.datenbank:GetSetting(key) end)
    local n = ok and tonumber(v) or nil
    return n or fallback
end
local function ensureWallet(citizenid)
    MySQL.insert.await('INSERT IGNORE INTO rp_mining_wallets (citizenid, coins) VALUES (?, 0)', { citizenid })
    return MySQL.single.await('SELECT * FROM rp_mining_wallets WHERE citizenid = ?', { citizenid })
end
local function ensureAccount(citizenid)
    local acc = MySQL.single.await('SELECT * FROM rp_accounts WHERE citizenid = ?', { citizenid })
    if not acc then
        local iban = 'DE' .. tostring(math.random(1000000000, 1999999999)) .. tostring(math.random(10000000, 99999999))
        MySQL.insert.await('INSERT INTO rp_accounts (citizenid, iban, balance, cash) VALUES (?, ?, 0, 0)', { citizenid, iban })
        acc = MySQL.single.await('SELECT * FROM rp_accounts WHERE citizenid = ?', { citizenid })
    end
    return acc
end
local function removeBalance(citizenid, amount, reason)
    amount = math.floor(amount * 100) / 100
    if amount <= 0 then return true end
    ensureAccount(citizenid)
    local changed = MySQL.update.await('UPDATE rp_accounts SET balance = balance - ? WHERE citizenid = ? AND balance >= ?', { amount, citizenid, amount })
    if not changed or changed == 0 then return false end
    local acc = MySQL.single.await('SELECT balance FROM rp_accounts WHERE citizenid = ?', { citizenid })
    MySQL.insert.await('INSERT INTO rp_transactions (citizenid, type, amount, balance_after, reason) VALUES (?, ?, ?, ?, ?)',
        { citizenid, 'auszahlung', -amount, acc.balance, reason or '' })
    return true
end
local function addBalance(citizenid, amount, reason)
    amount = math.floor(amount * 100) / 100
    if amount <= 0 then return false end
    ensureAccount(citizenid)
    MySQL.update.await('UPDATE rp_accounts SET balance = balance + ? WHERE citizenid = ?', { amount, citizenid })
    local acc = MySQL.single.await('SELECT balance FROM rp_accounts WHERE citizenid = ?', { citizenid })
    MySQL.insert.await('INSERT INTO rp_transactions (citizenid, type, amount, balance_after, reason) VALUES (?, ?, ?, ?, ?)',
        { citizenid, 'einzahlung', amount, acc.balance, reason or '' })
    return true
end
local function logMining(citizenid, action, coins, euro, note)
    MySQL.insert.await('INSERT INTO rp_mining_log (citizenid, action, coins, euro, note) VALUES (?, ?, ?, ?, ?)',
        { citizenid, action, coins or 0, euro or 0, note or '' })
end
-- Laufende Anlagen abrechnen: Ertrag, Stromkosten, Verschleiss. Kein Echtgeld.
local function settle(citizenid)
    local rigs = MySQL.query.await([[
        SELECT pr.*, r.coins_per_hour, r.power_cost_hour, r.label
        FROM rp_mining_player_rigs pr JOIN rp_mining_rigs r ON r.rig_key = pr.rig_key
        WHERE pr.citizenid = ? AND pr.running = 1]], { citizenid }) or {}
    local totalCoins = 0
    for _, rig in ipairs(rigs) do
        local elapsed = MySQL.scalar.await('SELECT TIMESTAMPDIFF(SECOND, ?, NOW())', { rig.last_tick }) or 0
        local hours = math.max(0, tonumber(elapsed) or 0) / 3600.0
        if hours > 0 then
            local factor = (tonumber(rig.overclock) == 1) and setting('mining_overclock_factor', 1.5) or 1.0
            local duty = MySQL.single.await('SELECT on_duty FROM rp_player_jobs WHERE citizenid = ? AND job = ?', { citizenid, 'mining' })
            if duty and tonumber(duty.on_duty) == 1 then factor = factor * setting('mining_duty_bonus', 1.25) end
            local coins = (tonumber(rig.coins_per_hour) or 0) * hours * factor
            local power = (tonumber(rig.power_cost_hour) or 0) * hours * factor
            local decay = setting('mining_condition_decay_hour', 2) * hours * ((tonumber(rig.overclock) == 1) and 2 or 1)
            local condition = math.max(0, (tonumber(rig.condition_pct) or 100) - decay)
            if not removeBalance(citizenid, power, 'Mining Stromkosten ' .. rig.label) then
                MySQL.update.await('UPDATE rp_mining_player_rigs SET running = 0, condition_pct = ?, last_tick = NOW() WHERE id = ?', { condition, rig.id })
                logMining(citizenid, 'stopp_strom', 0, 0, rig.rig_key)
            else
                ensureWallet(citizenid)
                MySQL.update.await('UPDATE rp_mining_wallets SET coins = coins + ? WHERE citizenid = ?', { coins, citizenid })
                MySQL.update.await('UPDATE rp_mining_player_rigs SET condition_pct = ?, running = ?, last_tick = NOW() WHERE id = ?',
                    { condition, condition > 10 and 1 or 0, rig.id })
                logMining(citizenid, 'ertrag', coins, -power, rig.rig_key)
                totalCoins = totalCoins + coins
            end
        end
    end
    return totalCoins
end
CreateThread(function()
    while true do
        Wait(60000)
        local rows = MySQL.query.await('SELECT DISTINCT citizenid FROM rp_mining_player_rigs WHERE running = 1') or {}
        for _, r in ipairs(rows) do settle(r.citizenid) end
    end
end)
local function openMenu(src, citizenid)
    settle(citizenid)
    local wallet = ensureWallet(citizenid)
    local rigs = MySQL.query.await([[
        SELECT r.rig_key, r.label, r.price, r.coins_per_hour, r.power_cost_hour,
               pr.id AS owned_id, pr.condition_pct, pr.running, pr.overclock
        FROM rp_mining_rigs r
        LEFT JOIN rp_mining_player_rigs pr ON pr.rig_key = r.rig_key AND pr.citizenid = ?
        WHERE r.active = 1 ORDER BY r.price]], { citizenid }) or {}
    for _, r in ipairs(rigs) do r.owned = r.owned_id ~= nil end
    TriggerClientEvent('mining:menu', src, {
        coins = math.floor((tonumber(wallet.coins) or 0) * 100) / 100,
        rate = setting('mining_coin_rate_euro', 2.5),
        dailyLimit = setting('mining_daily_sell_limit_euro', 500),
        rigs = rigs,
    })
    local loc = MySQL.single.await('SELECT x, y FROM rp_locations WHERE loc_key = ?', { 'mining_eisenach' })
    if loc then TriggerClientEvent('mining:waypoint', src, tonumber(loc.x), tonumber(loc.y)) end
end
RegisterCommand('mining', function(src, args)
    local citizenid = cid(src); if not citizenid then return end
    local action = args[1]
    if not action or action == 'menu' or action == 'status' then openMenu(src, citizenid) return end
    if action == 'kaufen' and args[2] then
        local rig = MySQL.single.await('SELECT * FROM rp_mining_rigs WHERE rig_key = ? AND active = 1', { args[2] })
        if not rig then notify(src, 'Anlage nicht gefunden.', 'error') return end
        local owned = MySQL.single.await('SELECT id FROM rp_mining_player_rigs WHERE citizenid = ? AND rig_key = ?', { citizenid, args[2] })
        if owned then notify(src, 'Diese Anlage hast du schon.', 'error') return end
        if not removeBalance(citizenid, tonumber(rig.price) or 0, 'Mining-Anlage ' .. rig.label) then
            notify(src, 'Nicht genug Geld auf dem Konto.', 'error') return
        end
        MySQL.insert.await('INSERT INTO rp_mining_player_rigs (citizenid, rig_key) VALUES (?, ?)', { citizenid, args[2] })
        logMining(citizenid, 'kauf', 0, -(tonumber(rig.price) or 0), args[2])
        notify(src, rig.label .. ' gekauft. Starten mit /mining starten ' .. args[2], 'success')
    elseif action == 'starten' and args[2] then
        local changed = MySQL.update.await('UPDATE rp_mining_player_rigs SET running = 1, last_tick = NOW() WHERE citizenid = ? AND rig_key = ? AND condition_pct > 10', { citizenid, args[2] })
        if changed and changed > 0 then
            TriggerClientEvent('mining:progress', src, 5, 'Mining-Anlage startet')
            notify(src, 'Anlage laeuft. Ertrag: Wartburg-Coin (nur Spielgeld).', 'success')
        else notify(src, 'Anlage nicht vorhanden oder Zustand zu schlecht. /mining warten', 'error') end
    elseif action == 'stoppen' then
        settle(citizenid)
        MySQL.update.await('UPDATE rp_mining_player_rigs SET running = 0 WHERE citizenid = ?', { citizenid })
        notify(src, 'Alle Anlagen gestoppt und abgerechnet.', 'success')
    elseif action == 'warten' then
        local cost = setting('mining_maintenance_cost', 75)
        if not removeBalance(citizenid, cost, 'Mining Wartung') then notify(src, 'Nicht genug Geld fuer die Wartung.', 'error') return end
        MySQL.update.await('UPDATE rp_mining_player_rigs SET condition_pct = 100 WHERE citizenid = ?', { citizenid })
        logMining(citizenid, 'wartung', 0, -cost, '')
        notify(src, 'Wartung fertig, Zustand 100 Prozent.', 'success')
    elseif action == 'uebertakten' then
        local row = MySQL.single.await('SELECT MAX(overclock) AS oc FROM rp_mining_player_rigs WHERE citizenid = ?', { citizenid })
        local newVal = (row and tonumber(row.oc) == 1) and 0 or 1
        MySQL.update.await('UPDATE rp_mining_player_rigs SET overclock = ? WHERE citizenid = ?', { newVal, citizenid })
        notify(src, newVal == 1 and 'Uebertaktung AN: mehr Ertrag, mehr Strom und Verschleiss.' or 'Uebertaktung AUS.', 'success')
    elseif action == 'verkaufen' then
        settle(citizenid)
        local wallet = ensureWallet(citizenid)
        local coins = tonumber(args[2]) or tonumber(wallet.coins) or 0
        coins = math.min(coins, tonumber(wallet.coins) or 0)
        if coins <= 0 then notify(src, 'Keine Wartburg-Coins vorhanden.', 'error') return end
        local rate = setting('mining_coin_rate_euro', 2.5)
        local euro = math.floor(coins * rate * 100) / 100
        local soldToday = MySQL.scalar.await("SELECT COALESCE(SUM(euro),0) FROM rp_mining_log WHERE citizenid = ? AND action = 'verkauf' AND DATE(created_at) = CURDATE()", { citizenid }) or 0
        local limit = setting('mining_daily_sell_limit_euro', 500)
        if (tonumber(soldToday) or 0) + euro > limit then
            notify(src, 'Tageslimit erreicht (' .. tostring(limit) .. ' Euro Spielgeld). Morgen geht es weiter.', 'error') return
        end
        local changed = MySQL.update.await('UPDATE rp_mining_wallets SET coins = coins - ? WHERE citizenid = ? AND coins >= ?', { coins, citizenid, coins })
        if not changed or changed == 0 then notify(src, 'Verkauf fehlgeschlagen.', 'error') return end
        addBalance(citizenid, euro, 'Wartburg-Coin Verkauf (Spielgeld)')
        logMining(citizenid, 'verkauf', -coins, euro, '')
        notify(src, ('%.2f Wartburg-Coin fuer %.2f Euro Spielgeld verkauft.'):format(coins, euro), 'success')
    else
        notify(src, '/mining | kaufen|starten ANLAGE | stoppen | warten | uebertakten | verkaufen [COINS]')
    end
end, false)
RegisterCommand('wartburgcoin', function(src)
    local citizenid = cid(src); if not citizenid then return end
    settle(citizenid)
    local wallet = ensureWallet(citizenid)
    notify(src, ('Wartburg-Coin: %.2f (fiktiv, nur Spielgeld). Menue: /mining'):format(tonumber(wallet.coins) or 0), 'success')
end, false)
