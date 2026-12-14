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

-- Bank
RegisterCommand('bankmenu', function(src)
    local citizenid = cid(src); if not citizenid then return end
    local acc = ensureAccount(citizenid)
    local sc = MySQL.single.await('SELECT score FROM rp_credit_scores WHERE citizenid = ?', { citizenid })
    local debt = MySQL.single.await("SELECT COALESCE(SUM(remaining),0) AS total FROM rp_debts WHERE citizenid = ? AND status <> 'abbezahlt'", { citizenid })
    notify(src, ('Konto %s | Bargeld %s | IBAN %s | Schufa %d | Schulden %s. /einzahlen, /abheben, /ueberweisen, /eckarte, /kredit, /schulden, /schufa'):format(euro(acc.balance), euro(acc.cash), acc.iban, tonumber(sc and sc.score) or 750, euro(tonumber(debt and debt.total) or 0)))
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

-- ===== Ingame-Bezahlen, EC-Karte, PayPal/Klarna, Schulden + Schufa (v6, Daniel) =====
-- Alles Ingame/SQL, keine echten Konten/Gelder. Methoden/Konten/Karten/Schulden in SQL.
local function settingNum(key, fallback)
    local row = MySQL.single.await('SELECT `value` AS setting_value FROM rp_settings WHERE setting_key = ?', { key })
    return tonumber(row and row.setting_value) or fallback
end
local function pinHash(citizenid, pin)
    local h = 5381
    local s = citizenid .. ':' .. tostring(pin) .. ':eisenach'
    for round = 1, 50 do
        for i = 1, #s do h = ((h * 33) + s:byte(i) + round) % 4294967296 end
    end
    return string.format('%08x%08x', h, (h * 2654435761) % 4294967296)
end
local function schufaScore(citizenid)
    local row = MySQL.single.await('SELECT score FROM rp_credit_scores WHERE citizenid = ?', { citizenid })
    if not row then
        local start = math.floor(settingNum('schufa_start_score', 750))
        MySQL.insert.await('INSERT IGNORE INTO rp_credit_scores (citizenid, score) VALUES (?, ?)', { citizenid, start })
        return start
    end
    return tonumber(row.score) or 750
end
local function schufaStufe(score)
    if score >= 900 then return 'sehr gut' elseif score >= 800 then return 'gut'
    elseif score >= 650 then return 'befriedigend' elseif score >= 500 then return 'ausreichend'
    elseif score >= 350 then return 'schlecht' else return 'sehr schlecht' end
end
local function schufaChange(citizenid, kind, delta, note)
    local score = math.max(0, math.min(1000, schufaScore(citizenid) + delta))
    MySQL.update.await('UPDATE rp_credit_scores SET score = ? WHERE citizenid = ?', { score, citizenid })
    MySQL.insert.await('INSERT INTO rp_schufa_entries (citizenid, kind, delta, score_after, note) VALUES (?, ?, ?, ?, ?)',
        { citizenid, kind, delta, score, note or '' })
    return score
end
exports('SchufaScore', schufaScore)
exports('SchufaChange', schufaChange)
local function totalDebt(citizenid)
    local row = MySQL.single.await("SELECT COALESCE(SUM(remaining),0) AS total FROM rp_debts WHERE citizenid = ? AND status <> 'abbezahlt'", { citizenid })
    return tonumber(row and row.total) or 0
end
exports('TotalDebt', totalDebt)
local function createDebt(citizenid, kind, label, principal, interestPercent, months)
    months = math.max(1, math.floor(months or 1))
    local total = principal * (1 + (interestPercent / 100) * (months / 12))
    local rate = total / months
    local days = math.floor(settingNum('schulden_abbuchung_tage', 30))
    local id = MySQL.insert.await([[INSERT INTO rp_debts (citizenid, kind, label, principal, interest_percent, total_amount, remaining, monthly_rate, months, next_due_at)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, DATE_ADD(NOW(), INTERVAL ? DAY))]],
        { citizenid, kind, label, principal, interestPercent, total, total, rate, months, days })
    return id, total, rate
end
exports('CreateDebt', createDebt)
local function payTx(citizenid, method, amount, fee, purpose, status)
    MySQL.insert.await('INSERT INTO rp_payment_transactions (citizenid, method_key, amount, fee, purpose, status) VALUES (?, ?, ?, ?, ?, ?)',
        { citizenid, method, amount, fee or 0, purpose or '', status or 'ok' })
end
local function paymentAccount(citizenid, provider)
    return MySQL.single.await('SELECT * FROM rp_player_payment_accounts WHERE citizenid = ? AND provider = ?', { citizenid, provider })
end
-- Zentrale Bezahlfunktion fuer Shops/Handyladen/Tankstelle/Autohaus.
-- Rueckgabe: ok, meldung. PIN nur bei EC/NFC ueber Limit noetig.
local function payWithMethod(src, citizenid, method, amount, purpose, pin)
    amount = tonumber(amount) or 0
    if amount <= 0 then return false, 'Ungueltiger Betrag.' end
    local m = MySQL.single.await('SELECT * FROM rp_payment_methods WHERE method_key = ? AND active = 1', { method })
    if not m then return false, 'Bezahlmethode unbekannt.' end
    if amount > tonumber(m.max_amount) then return false, ('Limit fuer %s: %s'):format(m.label, euro(m.max_amount)) end
    local fee = amount * (tonumber(m.fee_percent) or 0) / 100
    local total = amount + fee
    local ok, msg = false, 'Zahlung abgelehnt.'
    if method == 'bargeld' then
        ok = removeMoney(citizenid, 'cash', total, purpose); msg = ok and 'Bar bezahlt.' or 'Nicht genug Bargeld.'
    elseif method == 'sepa' then
        ok = removeMoney(citizenid, 'balance', total, purpose); msg = ok and 'Per SEPA vom Girokonto bezahlt.' or 'Nicht genug Guthaben auf dem Girokonto.'
    elseif method == 'ec' or method == 'nfc' then
        local card = MySQL.single.await('SELECT * FROM rp_ec_cards WHERE citizenid = ?', { citizenid })
        if not card then msg = 'Keine EC-Karte. Bei der Sparkasse: /eckarte beantragen PIN'
        elseif card.status ~= 'aktiv' then msg = 'EC-Karte gesperrt. /eckarte entsperren'
        else
            if card.spent_date ~= os.date('%Y-%m-%d') then
                MySQL.update.await('UPDATE rp_ec_cards SET spent_today = 0, spent_date = CURDATE() WHERE citizenid = ?', { citizenid }); card.spent_today = 0
            end
            local pinLimit = tonumber(m.requires_pin_above) or tonumber(card.contactless_limit) or 50
            if amount > pinLimit and pinHash(citizenid, pin or '') ~= card.pin_hash then
                local fails = (tonumber(card.pin_failures) or 0) + 1
                MySQL.update.await('UPDATE rp_ec_cards SET pin_failures = ?, status = ? WHERE citizenid = ?',
                    { fails, fails >= 3 and 'gesperrt' or 'aktiv', citizenid })
                msg = fails >= 3 and '3x falsche PIN: EC-Karte gesperrt!' or ('Falsche PIN (%d/3).'):format(fails)
            elseif tonumber(card.spent_today) + total > tonumber(card.daily_limit) then
                msg = 'Tageslimit der EC-Karte erreicht (' .. euro(card.daily_limit) .. ').'
            elseif removeMoney(citizenid, 'balance', total, purpose .. ' (EC)') then
                MySQL.update.await('UPDATE rp_ec_cards SET spent_today = spent_today + ?, pin_failures = 0 WHERE citizenid = ?', { total, citizenid })
                ok, msg = true, (method == 'nfc' and 'Per Handy-NFC bezahlt.' or 'Mit EC-Karte bezahlt.')
            else msg = 'Nicht genug Guthaben auf dem Girokonto.' end
        end
    elseif method == 'paypal' or method == 'gutschein' then
        local acc = paymentAccount(citizenid, method)
        if not acc or acc.status ~= 'aktiv' then msg = method == 'paypal' and 'Kein PayPal-Konto. /paypal eroeffnen NAME' or 'Kein Gutschein-Guthaben.'
        elseif tonumber(acc.balance) < total then msg = 'Nicht genug Guthaben auf dem ' .. m.label .. '-Konto (' .. euro(acc.balance) .. ').'
        else
            MySQL.update.await('UPDATE rp_player_payment_accounts SET balance = balance - ? WHERE citizenid = ? AND provider = ?', { total, citizenid, method })
            ok, msg = true, 'Mit ' .. m.label .. ' bezahlt.'
        end
    elseif method == 'visa' or method == 'mastercard' then
        local acc = paymentAccount(citizenid, method)
        if not acc or acc.status ~= 'aktiv' then msg = 'Keine ' .. m.label .. '. /kreditkarte ' .. method
        elseif tonumber(acc.balance) + total > tonumber(acc.credit_limit) then msg = 'Kreditkarten-Limit erreicht.'
        else
            MySQL.update.await('UPDATE rp_player_payment_accounts SET balance = balance + ? WHERE citizenid = ? AND provider = ?', { total, citizenid, method })
            createDebt(citizenid, 'sparkasse_kredit', m.label .. ': ' .. purpose, total, 0, 1)
            ok, msg = true, 'Mit ' .. m.label .. ' bezahlt (Monatsabrechnung).'
        end
    elseif method == 'klarna_rechnung' or method == 'klarna_raten' then
        local acc = paymentAccount(citizenid, 'klarna')
        local score = schufaScore(citizenid)
        if not acc or acc.status ~= 'aktiv' then msg = 'Kein Klarna-Konto. /klarna eroeffnen'
        elseif score < settingNum('schufa_min_klarna', 600) then msg = ('Klarna abgelehnt: Schufa-Score %d zu niedrig.'):format(score)
        elseif totalDebt(citizenid) + total > tonumber(acc.credit_limit) then msg = 'Klarna-Kreditrahmen erreicht (' .. euro(acc.credit_limit) .. ').'
        elseif method == 'klarna_rechnung' then
            createDebt(citizenid, 'klarna_rechnung', 'Klarna Rechnung: ' .. purpose, total, 0, 1)
            schufaChange(citizenid, 'klarna_rechnung', -5, purpose)
            ok, msg = true, 'Klarna Rechnung: in 30 Tagen faellig.'
        else
            local zins = settingNum('klarna_raten_zins', 11.9)
            local _, gesamt, rate = createDebt(citizenid, 'klarna_raten', 'Klarna Ratenkauf: ' .. purpose, total, zins, 12)
            schufaChange(citizenid, 'klarna_raten', -10, purpose)
            ok, msg = true, ('Klarna Ratenkauf: 12 x %s, gesamt %s.'):format(euro(rate), euro(gesamt))
        end
    end
    payTx(citizenid, method, amount, fee, purpose, ok and 'ok' or 'abgelehnt')
    return ok, msg
end
_G.EisenachPayWithMethod = payWithMethod
exports('PayWithMethod', function(src, citizenid, method, amount, purpose, pin)
    return payWithMethod(src, citizenid, method, amount, purpose, pin)
end)
local function nearBank(src)
    for _, b in ipairs(Config.Banks or {}) do if near(src, b.x, b.y, b.z, 8.0) then return true end end
    return false
end
RegisterCommand('eckarte', function(src, args)
    local citizenid = cid(src); if not citizenid then return end
    local action = (args[1] or 'info'):lower()
    local card = MySQL.single.await('SELECT * FROM rp_ec_cards WHERE citizenid = ?', { citizenid })
    if action == 'beantragen' or action == 'ersatz' then
        if not nearBank(src) then notify(src, 'EC-Karte nur bei der Sparkasse beantragen.', 'error') return end
        local pin = tostring(args[2] or '')
        if not pin:match('^%d%d%d%d$') then notify(src, '/eckarte beantragen PIN (genau 4 Ziffern, selbst waehlen)', 'error') return end
        if card and action == 'beantragen' then notify(src, 'Du hast schon eine EC-Karte. /eckarte ersatz PIN', 'error') return end
        local fee = settingNum('ec_card_fee', 10)
        if not removeMoney(citizenid, 'balance', fee, 'EC-Karte Gebuehr') then notify(src, 'Gebuehr: ' .. euro(fee) .. ' (Girokonto).', 'error') return end
        local number = '6720 ' .. math.random(1000, 9999) .. ' ' .. math.random(1000, 9999) .. ' ' .. math.random(1000, 9999)
        MySQL.insert.await([[INSERT INTO rp_ec_cards (citizenid, card_number, pin_hash, status, contactless_limit, daily_limit, expires_at)
            VALUES (?, ?, ?, 'aktiv', ?, ?, DATE_ADD(CURDATE(), INTERVAL 4 YEAR))
            ON DUPLICATE KEY UPDATE card_number = VALUES(card_number), pin_hash = VALUES(pin_hash), status = 'aktiv', pin_failures = 0, expires_at = VALUES(expires_at)]],
            { citizenid, number, pinHash(citizenid, pin), settingNum('ec_contactless_limit', 50), settingNum('ec_daily_limit', 1000) })
        MySQL.insert.await('INSERT INTO rp_inventory_extra (citizenid, item, amount) VALUES (?, ?, 1) ON DUPLICATE KEY UPDATE amount = 1', { citizenid, 'ec_karte' })
        pcall(function() exports.ox_inventory:AddItem(src, 'ec_karte', 1) end)
        notify(src, ('EC-Karte erhalten: %s | Kontaktlos bis %s, Tageslimit %s. PIN geheim halten!'):format(number, euro(settingNum('ec_contactless_limit', 50)), euro(settingNum('ec_daily_limit', 1000))), 'success')
    elseif action == 'sperren' and card then
        MySQL.update.await("UPDATE rp_ec_cards SET status = 'gesperrt' WHERE citizenid = ?", { citizenid })
        notify(src, 'EC-Karte gesperrt.', 'success')
    elseif action == 'entsperren' and card then
        if not nearBank(src) then notify(src, 'Entsperren nur bei der Sparkasse.', 'error') return end
        MySQL.update.await("UPDATE rp_ec_cards SET status = 'aktiv', pin_failures = 0 WHERE citizenid = ?", { citizenid })
        notify(src, 'EC-Karte entsperrt.', 'success')
    elseif card then
        notify(src, ('EC-Karte %s | Status %s | Kontaktlos %s | Tageslimit %s | Heute ausgegeben %s | gueltig bis %s'):format(
            card.card_number, card.status, euro(card.contactless_limit), euro(card.daily_limit), euro(card.spent_today), tostring(card.expires_at)))
    else notify(src, 'Keine EC-Karte. Bei der Sparkasse: /eckarte beantragen PIN', 'error') end
end, false)
RegisterCommand('paypal', function(src, args)
    local citizenid = cid(src); if not citizenid then return end
    local action = (args[1] or 'info'):lower()
    local acc = paymentAccount(citizenid, 'paypal')
    if action == 'eroeffnen' then
        if acc then notify(src, 'PayPal-Konto existiert schon: ' .. acc.account_name, 'error') return end
        local name = table.concat(args, ' ', 2)
        if #name < 3 then notify(src, '/paypal eroeffnen NAME (Ingame-Name, z. B. max@eisenach.rp)', 'error') return end
        MySQL.insert.await('INSERT INTO rp_player_payment_accounts (citizenid, provider, account_name) VALUES (?, ?, ?)', { citizenid, 'paypal', name })
        notify(src, 'Ingame-PayPal-Konto eroeffnet: ' .. name .. ' | Aufladen: /paypal aufladen BETRAG', 'success')
    elseif action == 'aufladen' then
        local amount = tonumber(args[2]) or 0
        if not acc then notify(src, 'Erst /paypal eroeffnen NAME', 'error') return end
        if amount <= 0 or not removeMoney(citizenid, 'balance', amount, 'PayPal Aufladung') then notify(src, 'Nicht genug Guthaben auf dem Girokonto.', 'error') return end
        MySQL.update.await('UPDATE rp_player_payment_accounts SET balance = balance + ? WHERE citizenid = ? AND provider = ?', { amount, citizenid, 'paypal' })
        notify(src, euro(amount) .. ' auf PayPal geladen. Neues Guthaben: ' .. euro(tonumber(acc.balance) + amount), 'success')
    elseif acc then notify(src, ('PayPal %s | Guthaben %s | Status %s'):format(acc.account_name, euro(acc.balance), acc.status))
    else notify(src, 'Kein PayPal-Konto. /paypal eroeffnen NAME', 'error') end
end, false)
RegisterCommand('klarna', function(src, args)
    local citizenid = cid(src); if not citizenid then return end
    local acc = paymentAccount(citizenid, 'klarna')
    if (args[1] or ''):lower() == 'eroeffnen' then
        if acc then notify(src, 'Klarna-Konto existiert schon.', 'error') return end
        local score = schufaScore(citizenid)
        if score < settingNum('schufa_min_klarna', 600) then
            notify(src, ('Klarna abgelehnt: Schufa-Score %d (%s), noetig %d.'):format(score, schufaStufe(score), settingNum('schufa_min_klarna', 600)), 'error') return
        end
        local limit = score >= 900 and 5000 or score >= 800 and 3000 or score >= 700 and 2000 or 1000
        MySQL.insert.await('INSERT INTO rp_player_payment_accounts (citizenid, provider, account_name, credit_limit) VALUES (?, ?, ?, ?)',
            { citizenid, 'klarna', 'Klarna ' .. citizenid, limit })
        schufaChange(citizenid, 'klarna_konto', -5, 'Klarna-Konto eroeffnet')
        notify(src, ('Ingame-Klarna-Konto eroeffnet. Kreditrahmen %s (Schufa %d).'):format(euro(limit), score), 'success')
    elseif acc then
        notify(src, ('Klarna | Rahmen %s | Schulden gesamt %s | Status %s | Schufa %d (%s)'):format(euro(acc.credit_limit), euro(totalDebt(citizenid)), acc.status, schufaScore(citizenid), schufaStufe(schufaScore(citizenid))))
    else notify(src, 'Kein Klarna-Konto. /klarna eroeffnen', 'error') end
end, false)
RegisterCommand('kreditkarte', function(src, args)
    local citizenid = cid(src); if not citizenid then return end
    local provider = (args[1] or ''):lower()
    if provider ~= 'visa' and provider ~= 'mastercard' then notify(src, '/kreditkarte visa oder /kreditkarte mastercard (bei der Sparkasse)', 'error') return end
    if not nearBank(src) then notify(src, 'Kreditkarte nur bei der Sparkasse beantragen.', 'error') return end
    if paymentAccount(citizenid, provider) then notify(src, 'Diese Kreditkarte hast du schon.', 'error') return end
    local score = schufaScore(citizenid)
    if score < settingNum('schufa_min_kredit', 650) then notify(src, ('Abgelehnt: Schufa-Score %d zu niedrig.'):format(score), 'error') return end
    local limit = score >= 900 and 10000 or score >= 800 and 5000 or 2500
    MySQL.insert.await('INSERT INTO rp_player_payment_accounts (citizenid, provider, account_name, credit_limit) VALUES (?, ?, ?, ?)',
        { citizenid, provider, provider .. ' ' .. citizenid, limit })
    MySQL.insert.await('INSERT INTO rp_inventory_extra (citizenid, item, amount) VALUES (?, ?, 1) ON DUPLICATE KEY UPDATE amount = 1', { citizenid, 'kreditkarte_' .. provider })
    pcall(function() exports.ox_inventory:AddItem(src, 'kreditkarte_' .. provider, 1) end)
    schufaChange(citizenid, 'kreditkarte', -5, provider)
    notify(src, ('Kreditkarte %s erhalten. Limit %s, Monatsabrechnung.'):format(provider, euro(limit)), 'success')
end, false)
RegisterCommand('schufa', function(src)
    local citizenid = cid(src); if not citizenid then return end
    local score = schufaScore(citizenid)
    local rows = MySQL.query.await('SELECT * FROM rp_schufa_entries WHERE citizenid = ? ORDER BY id DESC LIMIT 8', { citizenid }) or {}
    local parts = { ('Schufa-Score: %d/1000 (%s) | Schulden: %s'):format(score, schufaStufe(score), euro(totalDebt(citizenid))) }
    for _, r in ipairs(rows) do parts[#parts + 1] = ('%s %+d -> %d %s'):format(r.kind, r.delta, r.score_after, r.note or '') end
    notify(src, table.concat(parts, ' | '))
end, false)
RegisterCommand('schulden', function(src, args)
    local citizenid = cid(src); if not citizenid then return end
    if (args[1] or ''):lower() == 'zahlen' then
        local id = tonumber(args[2]) or 0
        local debt = MySQL.single.await("SELECT * FROM rp_debts WHERE id = ? AND citizenid = ? AND status <> 'abbezahlt'", { id, citizenid })
        if not debt then notify(src, 'Schuld nicht gefunden. /schulden zeigt die Liste.', 'error') return end
        local amount = math.min(tonumber(debt.monthly_rate), tonumber(debt.remaining))
        if not removeMoney(citizenid, 'balance', amount, 'Rate ' .. debt.label) then notify(src, 'Nicht genug Guthaben fuer Rate ' .. euro(amount), 'error') return end
        local remaining = tonumber(debt.remaining) - amount
        MySQL.update.await('UPDATE rp_debts SET remaining = ?, paid_months = paid_months + 1, reminder_level = 0, status = ?, next_due_at = DATE_ADD(NOW(), INTERVAL ? DAY) WHERE id = ?',
            { remaining, remaining <= 0.01 and 'abbezahlt' or 'aktiv', math.floor(settingNum('schulden_abbuchung_tage', 30)), id })
        MySQL.insert.await('INSERT INTO rp_debt_installments (debt_id, citizenid, amount, status, paid_at) VALUES (?, ?, ?, ?, NOW())', { id, citizenid, amount, 'bezahlt' })
        local score = schufaChange(citizenid, 'rate_puenktlich', 3, debt.label)
        notify(src, ('Rate %s bezahlt. Restschuld %s. Schufa jetzt %d.'):format(euro(amount), euro(math.max(0, remaining)), score), 'success')
        return
    end
    local rows = MySQL.query.await("SELECT * FROM rp_debts WHERE citizenid = ? AND status <> 'abbezahlt' ORDER BY next_due_at", { citizenid }) or {}
    if #rows == 0 then notify(src, 'Keine Schulden. Schufa: ' .. schufaScore(citizenid) .. ' (' .. schufaStufe(schufaScore(citizenid)) .. ')', 'success') return end
    local parts = { 'Schulden gesamt ' .. euro(totalDebt(citizenid)) .. ':' }
    for _, d in ipairs(rows) do
        parts[#parts + 1] = ('#%d %s Rest %s Rate %s Status %s faellig %s'):format(d.id, d.label, euro(d.remaining), euro(d.monthly_rate), d.status, tostring(d.next_due_at))
    end
    parts[#parts + 1] = 'Rate zahlen: /schulden zahlen ID'
    notify(src, table.concat(parts, ' | '))
end, false)
RegisterCommand('kredit', function(src, args)
    local citizenid = cid(src); if not citizenid then return end
    local amount, months = tonumber(args[1]) or 0, math.floor(tonumber(args[2]) or 12)
    if amount <= 0 or months < 3 or months > 60 then notify(src, '/kredit BETRAG MONATE (3-60) bei der Sparkasse. Achtung: Kredit = Schulden + Zinsen!', 'error') return end
    if not nearBank(src) then notify(src, 'Kredit nur bei der Sparkasse.', 'error') return end
    local score = schufaScore(citizenid)
    if score < settingNum('schufa_min_kredit', 650) then notify(src, ('Kredit abgelehnt: Schufa-Score %d (%s) zu niedrig.'):format(score, schufaStufe(score)), 'error') return end
    local maxBetrag = math.min(settingNum('kredit_max_betrag', 50000), score >= 900 and 50000 or score >= 800 and 30000 or 15000)
    if amount > maxBetrag then notify(src, 'Maximaler Kredit fuer deine Bonitaet: ' .. euro(maxBetrag), 'error') return end
    local zins = settingNum('kredit_basis_zins', 6.9) + (score >= 900 and -2 or score >= 800 and -1 or score >= 700 and 0 or 2.5)
    if (args[3] or ''):lower() ~= 'ja' then
        local total = amount * (1 + (zins / 100) * (months / 12))
        notify(src, ('WARNUNG Kredit: %s, Zins %.1f%%, %d Monate, Rate %s, Gesamtkosten %s. Bestaetigen: /kredit %d %d ja'):format(
            euro(amount), zins, months, euro(total / months), euro(total), math.floor(amount), months), 'error')
        return
    end
    local _, total, rate = createDebt(citizenid, 'sparkasse_kredit', 'Sparkassen-Kredit', amount, zins, months)
    addMoney(citizenid, 'balance', amount, 'Kredit Auszahlung')
    schufaChange(citizenid, 'kredit_aufgenommen', -15, euro(amount))
    notify(src, ('Kredit ausgezahlt: %s. Rate %s x %d, gesamt %s.'):format(euro(amount), euro(rate), months, euro(total)), 'success')
    log('kredit', citizenid, euro(amount))
end, false)
RegisterCommand('kontoauszug', function(src)
    local citizenid = cid(src); if not citizenid then return end
    local rows = MySQL.query.await('SELECT * FROM rp_payment_transactions WHERE citizenid = ? ORDER BY id DESC LIMIT 10', { citizenid }) or {}
    if #rows == 0 then notify(src, 'Noch keine Buchungen.') return end
    local parts = {}
    for _, r in ipairs(rows) do parts[#parts + 1] = ('%s %s %s %s'):format(r.method_key, euro(r.amount), r.status, r.purpose or '') end
    notify(src, table.concat(parts, ' | '))
end, false)
-- Monatliche Schulden-Abbuchung mit Mahnstufen, Inkasso, Pfaendung
CreateThread(function()
    while true do
        Wait(60 * 60 * 1000)
        local due = MySQL.query.await("SELECT * FROM rp_debts WHERE status <> 'abbezahlt' AND next_due_at IS NOT NULL AND next_due_at <= NOW() LIMIT 100") or {}
        for _, d in ipairs(due) do
            local amount = math.min(tonumber(d.monthly_rate), tonumber(d.remaining))
            if removeMoney(d.citizenid, 'balance', amount, 'Rate ' .. d.label) then
                local remaining = tonumber(d.remaining) - amount
                MySQL.update.await('UPDATE rp_debts SET remaining = ?, paid_months = paid_months + 1, reminder_level = 0, status = ?, next_due_at = DATE_ADD(NOW(), INTERVAL ? DAY) WHERE id = ?',
                    { remaining, remaining <= 0.01 and 'abbezahlt' or 'aktiv', math.floor(settingNum('schulden_abbuchung_tage', 30)), d.id })
                MySQL.insert.await('INSERT INTO rp_debt_installments (debt_id, citizenid, amount, status, paid_at) VALUES (?, ?, ?, ?, NOW())', { d.id, d.citizenid, amount, 'bezahlt' })
                schufaChange(d.citizenid, 'rate_puenktlich', 3, d.label)
            else
                local level = math.min(3, (tonumber(d.reminder_level) or 0) + 1)
                local fee = settingNum('mahngebuehr_' .. level, level * 10)
                local status = level >= 3 and 'inkasso' or 'mahnung'
                MySQL.update.await('UPDATE rp_debts SET reminder_level = ?, status = ?, remaining = remaining + ?, next_due_at = DATE_ADD(NOW(), INTERVAL 7 DAY) WHERE id = ?',
                    { level, status, fee, d.id })
                MySQL.insert.await('INSERT INTO rp_debt_installments (debt_id, citizenid, amount, fee, status) VALUES (?, ?, ?, ?, ?)',
                    { d.id, d.citizenid, amount, fee, level >= 3 and 'inkasso' or 'verspaetet' })
                schufaChange(d.citizenid, level >= 3 and 'inkasso' or 'mahnung', level >= 3 and -60 or -25, d.label)
                if level >= 3 then
                    -- Pfaendung: alles ueber der Pfaendungsgrenze wird eingezogen
                    local acc = ensureAccount(d.citizenid)
                    local seize = math.max(0, tonumber(acc.balance) - settingNum('pfaendungsgrenze', 1500))
                    seize = math.min(seize, tonumber(d.remaining) + fee)
                    if seize > 0 and removeMoney(d.citizenid, 'balance', seize, 'Pfaendung ' .. d.label) then
                        MySQL.update.await('UPDATE rp_debts SET remaining = GREATEST(0, remaining - ?), status = ? WHERE id = ?',
                            { seize, 'gepfaendet', d.id })
                        schufaChange(d.citizenid, 'pfaendung', -40, d.label)
                    end
                end
                log('schulden', d.citizenid, ('Mahnung Stufe %d: %s'):format(level, d.label))
            end
        end
    end
end)

-- Rechnungen
local invoiceJobs = { police = true, ambulance = true, feuerwehr = true, mechanic = true, richter = true }
RegisterCommand('rechnung', function(src, args)
    local citizenid = cid(src); if not citizenid then return end
    local action = args[1]
    if action == 'stellen' then
        local job = jobOf(src)
        if not invoiceJobs[job] or not onDuty(src, job) then
            notify(src, 'Rechnungen nur als Polizei/Medic/Feuerwehr/Mechaniker/Richter im Dienst.', 'error'); return
        end
        local target, amount = tonumber(args[2]), tonumber(args[3])
        local reason = table.concat(args, ' ', 4)
        local maxAmount = tonumber(setting('invoice_max_amount', 50000)) or 50000
        if not target or not amount or amount <= 0 or amount > maxAmount or reason == '' then
            notify(src, '/rechnung stellen SPIELERID BETRAG GRUND (max. ' .. euro(maxAmount) .. ')', 'error'); return
        end
        local targetCid = cid(target); if not targetCid or targetCid == citizenid then notify(src, 'Spieler nicht online.', 'error'); return end
        local dueDays = tonumber(setting('invoice_due_days', 7)) or 7
        local id = MySQL.insert.await([[INSERT INTO rp_invoices
            (issuer_citizenid, issuer_job, target_citizenid, amount, reason, due_at)
            VALUES (?, ?, ?, ?, ?, DATE_ADD(NOW(), INTERVAL ? DAY))]],
            { citizenid, job, targetCid, amount, reason, dueDays })
        giveItem(target, 'rechnung', 1)
        notify(src, 'Rechnung #' .. id .. ' gestellt: ' .. euro(amount), 'success')
        notify(target, 'Neue Rechnung #' .. id .. ': ' .. euro(amount) .. ' - ' .. reason .. '. /rechnungen', 'inform')
    elseif action == 'zahlen' then
        local id = tonumber(args[2])
        local inv = id and MySQL.single.await("SELECT * FROM rp_invoices WHERE id = ? AND target_citizenid = ? AND status = 'offen'", { id, citizenid })
        if not inv then notify(src, 'Offene Rechnung nicht gefunden. /rechnungen', 'error'); return end
        if not removeMoney(citizenid, 'balance', tonumber(inv.amount), 'Rechnung #' .. id .. ' ' .. inv.reason) then
            notify(src, 'Nicht genug Guthaben: ' .. euro(inv.amount), 'error'); return
        end
        local changed = MySQL.update.await("UPDATE rp_invoices SET status = 'bezahlt', paid_at = NOW() WHERE id = ? AND status = 'offen'", { id })
        if not changed or changed == 0 then addMoney(citizenid, 'balance', tonumber(inv.amount), 'Rueckbuchung Rechnung #' .. id); return end
        addMoney(inv.issuer_citizenid, 'balance', tonumber(inv.amount), 'Rechnung #' .. id .. ' bezahlt')
        schufa(citizenid, 2, 'rechnung_bezahlt', 'Rechnung #' .. id .. ' puenktlich bezahlt')
        notify(src, 'Rechnung #' .. id .. ' bezahlt: ' .. euro(inv.amount), 'success')
    else
        notify(src, '/rechnung stellen SPIELERID BETRAG GRUND | /rechnung zahlen ID | /rechnungen', 'inform')
    end
end, false)
RegisterCommand('rechnungen', function(src)
    local citizenid = cid(src); if not citizenid then return end
    local rows = MySQL.query.await("SELECT * FROM rp_invoices WHERE target_citizenid = ? AND status = 'offen' ORDER BY due_at", { citizenid }) or {}
    if #rows == 0 then notify(src, 'Keine offenen Rechnungen.', 'success'); return end
    local lines = {}
    for _, r in ipairs(rows) do lines[#lines + 1] = '#' .. r.id .. ' ' .. euro(r.amount) .. ' ' .. r.reason .. ' (' .. r.issuer_job .. ')' end
    notify(src, table.concat(lines, ' | ') .. ' - zahlen: /rechnung zahlen ID', 'inform')
end, false)
-- Ueberfaellige Rechnungen -> Schulden/Inkasso + Schufa (stuendlich)
CreateThread(function()
    while true do
        Wait(3600000)
        local rows = MySQL.query.await("SELECT * FROM rp_invoices WHERE status = 'offen' AND due_at IS NOT NULL AND due_at < NOW()") or {}
        for _, inv in ipairs(rows) do
            local debtId = MySQL.insert.await([[INSERT INTO rp_debts
                (citizenid, kind, label, principal, total_amount, remaining, monthly_rate, months, status, next_due_at)
                VALUES (?, 'inkasso', ?, ?, ?, ?, ?, 1, 'inkasso', DATE_ADD(NOW(), INTERVAL 30 DAY))]],
                { inv.target_citizenid, 'Rechnung #' .. inv.id .. ' ' .. inv.reason, inv.amount, inv.amount, inv.amount, inv.amount })
            MySQL.update.await("UPDATE rp_invoices SET status = 'inkasso', debt_id = ? WHERE id = ?", { debtId, inv.id })
            schufa(inv.target_citizenid, -25, 'rechnung_inkasso', 'Rechnung #' .. inv.id .. ' nicht bezahlt')
            log('rechnung', inv.target_citizenid, 'Rechnung #' .. inv.id .. ' ins Inkasso')
        end
    end
end)

