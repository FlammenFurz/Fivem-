-- Spieldaten aus SQL (datenbank-Cache), Reload per /dbreload
CreateThread(function() while not exports.datenbank:IsReady() do Wait(100) end Config = exports.datenbank:GetConfig('handy') end)
AddEventHandler('datenbank:reloaded', function() Config = exports.datenbank:GetConfig('handy') end)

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

-- Shops (Preise/Bestand aus SQL)
RegisterNetEvent('handy:shop', function(shopId)
    local items = MySQL.query.await('SELECT s.*, i.label AS item_label, i.description, i.image, i.weight FROM rp_shop_items s JOIN rp_items i ON i.item_key = s.item AND i.active = 1 WHERE s.shop = ? ORDER BY i.label', { shopId })
    TriggerClientEvent('handy:shopMenu', source, shopId, items or {})
end)
RegisterNetEvent('handy:buy', function(shopId, item, method, pin)
    local src = source; local citizenid = cid(src); if not citizenid then return end
    if not cooldown(src, 'buy', 1) then return end
    local row = MySQL.single.await('SELECT * FROM rp_shop_items WHERE shop = ? AND item = ?', { shopId, item })
    if not row or row.stock <= 0 then notify(src, 'Nicht vorraetig.', 'error') return end
    local paid, payMsg = _G.EisenachPayWithMethod(src, citizenid, method or 'bargeld', tonumber(row.price), 'Kauf ' .. row.label, pin)
    if not paid then notify(src, payMsg, 'error') return end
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
-- Handy: nur auf Aufruf (Taste I oder /handy), ESC schliesst (Client-NUI).
-- Nummer, Kontakte, SMS in SQL. Anrufe: polizei.
local function phoneModel(citizenid)
    local row = MySQL.single.await([[SELECT m.*, c.phone_battery FROM rp_characters c
        LEFT JOIN rp_phone_models m ON m.model_key = c.phone_model
        WHERE c.citizenid = ?]], { citizenid })
    if row and row.model_key then return row end
    return MySQL.single.await("SELECT *, 100 AS phone_battery FROM rp_phone_models WHERE model_key = 'nokia_g42'")
end
local function settingNumber(key, fallback)
    local ok, row = pcall(function() return MySQL.single.await('SELECT value FROM rp_settings WHERE setting_key = ?', { key }) end)
    if ok and row then return tonumber(row.value) or fallback end
    return fallback
end
local function playerSim(citizenid)
    return MySQL.single.await([[SELECT s.*, p.label AS plan_label, p.type AS plan_type,
            p.monthly_price, p.data_gb, p.minutes, p.sms, p.flat_calls, p.flat_sms,
            pr.name AS provider_name, pr.network_quality, pr.color AS provider_color
        FROM rp_player_sims s
        JOIN rp_sim_plans p ON p.plan_key = s.plan_key
        JOIN rp_sim_providers pr ON pr.provider_key = s.provider_key
        WHERE s.citizenid = ?]], { citizenid })
end
local function simPayload(citizenid)
    local sim = playerSim(citizenid)
    if not sim then return nil end
    return {
        provider = sim.provider_name, providerKey = sim.provider_key,
        plan = sim.plan_label, planKey = sim.plan_key, type = sim.plan_type,
        number = sim.number, credit = tonumber(sim.credit) or 0,
        dataGb = tonumber(sim.data_gb) or 0, dataUsedMb = tonumber(sim.data_used_mb) or 0,
        minutesUsed = sim.minutes_used, smsUsed = sim.sms_used,
        monthlyPrice = tonumber(sim.monthly_price) or 0,
        networkQuality = sim.network_quality, color = sim.provider_color,
        status = sim.status, nextBilling = sim.next_billing_at,
        contractEnd = sim.contract_end_at, cancelAt = sim.cancel_at,
    }
end
-- Regeln: ohne SIM keine Anrufe/SMS (Notruf immer, wird hier nicht geprueft),
-- Prepaid ohne Guthaben keine ausgehenden Anrufe/SMS, Vertrag gesperrt = nein.
local function canUsePhone(citizenid, kind)
    local sim = playerSim(citizenid)
    if not sim or sim.status == 'gekuendigt' then
        return false, 'Keine SIM-Karte. SIM im Handyladen Eisenach kaufen (/handyladen). Notruf 110/112 geht immer.'
    end
    if sim.status == 'gesperrt' then
        return false, 'Deine SIM ist gesperrt (Vertrag nicht bezahlt). Im Handyladen klaeren.'
    end
    if sim.plan_type == 'prepaid' then
        local cost = kind == 'sms' and settingNumber('sim_sms_cost', 0.09)
            or settingNumber('sim_call_cost_per_minute', 0.09)
        local included = kind == 'sms' and (sim.sms_used < sim.sms) or (sim.minutes_used < sim.minutes)
        if not included and (tonumber(sim.credit) or 0) < cost then
            return false, 'Prepaid-Guthaben leer. Im Handyladen aufladen (10/20/50 Euro). Eingehende Anrufe gehen weiterhin.'
        end
    end
    return true, nil, sim
end
exports('CanUsePhone', function(citizenid, kind)
    local ok, reason = canUsePhone(citizenid, kind or 'call')
    return ok, reason
end)
local function chargeSim(citizenid, kind, seconds)
    local sim = playerSim(citizenid); if not sim then return end
    local minutes = kind == 'call' and math.max(1, math.ceil((seconds or 60) / 60)) or 0
    local dataMb = kind == 'call' and settingNumber('sim_data_per_call_mb', 1)
        or settingNumber('sim_data_per_sms_mb', 0.01)
    local cost = 0
    if sim.plan_type == 'prepaid' then
        if kind == 'call' and sim.minutes_used + minutes > sim.minutes then
            cost = (sim.minutes_used + minutes - sim.minutes) * settingNumber('sim_call_cost_per_minute', 0.09)
        elseif kind == 'sms' and sim.sms_used + 1 > sim.sms then
            cost = settingNumber('sim_sms_cost', 0.09)
        end
    end
    MySQL.update.await([[UPDATE rp_player_sims SET credit = GREATEST(0, credit - ?),
        data_used_mb = data_used_mb + ?, minutes_used = minutes_used + ?,
        sms_used = sms_used + ? WHERE citizenid = ?]],
        { cost, dataMb, minutes, kind == 'sms' and 1 or 0, citizenid })
end
exports('ChargeCall', function(citizenid, seconds) chargeSim(citizenid, 'call', seconds) end)
local function sendPhone(src)
    local citizenid = cid(src); if not citizenid then return end
    local ch = MySQL.single.await('SELECT * FROM rp_characters WHERE citizenid = ?', { citizenid })
    local acc = ensureAccount(citizenid)
    local unread = MySQL.scalar.await('SELECT COUNT(*) FROM rp_phone_messages WHERE to_citizenid = ? AND read_at IS NULL', { citizenid }) or 0
    local missed = MySQL.scalar.await("SELECT COUNT(*) FROM rp_phone_calls WHERE to_citizenid = ? AND status = 'verpasst'", { citizenid }) or 0
    local active = MySQL.single.await([[SELECT to_number, status FROM rp_phone_calls
        WHERE status IN ('klingelt', 'verbunden') AND (from_citizenid = ? OR to_citizenid = ?)
        ORDER BY id DESC LIMIT 1]], { citizenid, citizenid })
    local model = phoneModel(citizenid)
    TriggerClientEvent('handy:phoneOpen', src, {
        number = (simPayload(citizenid) and simPayload(citizenid).number) or 'Keine SIM',
        sim = simPayload(citizenid),
        model = model and {
            key = model.model_key, brand = model.brand, label = model.label,
            color = model.color, accent = model.accent, storage = model.storage_gb,
            camera = model.camera, batteryMah = model.battery_mah,
            battery = model.phone_battery or 100, ringtone = model.ringtone_name,
            pattern = model.ringtone_pattern, image = model.image,
        } or nil,
        ringtoneVolume = settingNumber('phone_ringtone_volume', 70),
        ringtoneMuted = settingNumber('phone_ringtone_muted', 0) == 1,
        owner = ch and ((ch.firstname or '') .. ' ' .. (ch.lastname or '')) or 'Handy',
        unread = unread, missed = missed, balance = tonumber(acc.balance) or 0,
        activeCall = active and (active.to_number .. ' (' .. active.status .. ')') or nil,
    })
end
RegisterCommand('handy', sendPhone, false)
RegisterNetEvent('handy:phoneRequest', function() sendPhone(source) end)

-- Charakter-Menue: nur auf Aufruf (F5 oder /charakter), Daten aus SQL.
local function sendCharacter(src)
    local citizenid = cid(src); if not citizenid then return end
    local ch = MySQL.single.await('SELECT * FROM rp_characters WHERE citizenid = ?', { citizenid })
    if not ch then return end
    local acc = ensureAccount(citizenid)
    local job = MySQL.single.await('SELECT label FROM rp_jobs WHERE name = ?', { ch.job })
    local grade = MySQL.single.await('SELECT label, salary_hour FROM rp_job_grades WHERE job = ? AND grade = ?', { ch.job, ch.job_grade })
    local licenses = MySQL.query.await('SELECT type FROM rp_licenses WHERE citizenid = ?', { citizenid }) or {}
    local lic = {}
    for _, l in ipairs(licenses) do lic[#lic + 1] = l.type end
    local skills = {}
    for _, sk in ipairs(Config.Skills or {}) do
        local xp = MySQL.scalar.await('SELECT xp FROM rp_skills WHERE citizenid = ? AND skill = ?', { citizenid, sk }) or 0
        skills[#skills + 1] = { name = sk, level = math.min(10, math.floor(xp / 100) + 1), xp = xp }
    end
    local needs = MySQL.single.await('SELECT hunger, thirst, stress FROM rp_needs WHERE citizenid = ?', { citizenid })
        or { hunger = 100, thirst = 100, stress = 0 }
    TriggerClientEvent('handy:characterMenu', src, {
        name = (ch.firstname or '') .. ' ' .. (ch.lastname or ''),
        citizenid = citizenid, phone = ch.phone,
        job = job and job.label or ch.job, grade = grade and grade.label or '-',
        salary = grade and tonumber(grade.salary_hour) or 0,
        secondJob = ch.second_job, cash = tonumber(acc.cash) or 0,
        balance = tonumber(acc.balance) or 0, iban = acc.iban,
        licenses = lic, skills = skills, needs = needs,
        outfit = ch.current_outfit,
        sim = simPayload(citizenid),
        phoneModel = (function() local m = phoneModel(citizenid)
            return m and { label = m.label, brand = m.brand, color = m.color,
                storage = m.storage_gb, camera = m.camera, battery = m.phone_battery or 100,
                batteryMah = m.battery_mah, ringtone = m.ringtone_name } or nil end)(),
    })
end
RegisterCommand('charakter', sendCharacter, false)
RegisterCommand('character', sendCharacter, false)

-- Handyladen Eisenach: echte Marken/Modelle aus rp_phone_models kaufen.
-- Altes Handy wird mit phone_tradein_percent angerechnet, Besitz in SQL.
RegisterNetEvent('handy:phoneModelRequest', function()
    local src = source; local citizenid = cid(src); if not citizenid then return end
    local m = phoneModel(citizenid)
    if m then
        TriggerClientEvent('handy:phoneModel', src, {
            label = m.label, ringtone = m.ringtone_name, pattern = m.ringtone_pattern,
            accent = m.accent, volume = settingNumber('phone_ringtone_volume', 70),
            muted = settingNumber('phone_ringtone_muted', 0) == 1,
        })
    end
end)
local function sendPhoneShop(src)
    local citizenid = cid(src); if not citizenid then return end
    local shop = Config.PhoneShop
    if shop and not near(src, shop.x, shop.y, shop.z, 8.0) then
        notify(src, 'Handys gibt es im Handyladen Eisenach (Wegpunkt gesetzt).', 'warning')
        TriggerClientEvent('handy:waypoint', src, shop.x, shop.y, shop.name)
        return
    end
    local models = MySQL.query.await('SELECT * FROM rp_phone_models WHERE active = 1 ORDER BY sort_order, price') or {}
    local current = phoneModel(citizenid)
    local plans = MySQL.query.await([[SELECT p.*, pr.name AS provider_name,
            pr.network_quality, pr.color AS provider_color, pr.prefixes
        FROM rp_sim_plans p JOIN rp_sim_providers pr ON pr.provider_key = p.provider_key
        WHERE p.active = 1 AND pr.active = 1 ORDER BY pr.sort_order, p.sort_order]]) or {}
    TriggerClientEvent('handy:phoneShopMenu', src, {
        models = models, currentKey = current and current.model_key or nil,
        currentLabel = current and current.label or '-',
        tradeinPercent = settingNumber('phone_tradein_percent', 30),
        plans = plans, sim = simPayload(citizenid),
    })
end
RegisterCommand('handyladen', sendPhoneShop, false)
RegisterNetEvent('handy:phoneShop', function() sendPhoneShop(source) end)
RegisterNetEvent('handy:buyPhone', function(modelKey, payKind)
    local src = source; local citizenid = cid(src); if not citizenid then return end
    local shop = Config.PhoneShop
    if shop and not near(src, shop.x, shop.y, shop.z, 8.0) then
        notify(src, 'Kauf nur im Handyladen Eisenach.', 'error') return
    end
    local model = MySQL.single.await('SELECT * FROM rp_phone_models WHERE model_key = ? AND active = 1', { modelKey })
    if not model then notify(src, 'Modell nicht gefunden.', 'error') return end
    local current = phoneModel(citizenid)
    if current and current.model_key == modelKey then notify(src, 'Dieses Handy hast du schon.', 'warning') return end
    local tradein = current and math.floor(tonumber(current.price) * settingNumber('phone_tradein_percent', 30) / 100) or 0
    local price = math.max(0, tonumber(model.price) - tradein)
    local kind = payKind == 'cash' and 'cash' or 'balance'
    if price > 0 and not removeMoney(citizenid, kind, price, 'Handy: ' .. model.label) then
        notify(src, 'Nicht genug ' .. (kind == 'cash' and 'Bargeld' or 'Guthaben') .. ': ' .. price .. ' Euro (mit Altgeräte-Anrechnung).', 'error')
        return
    end
    MySQL.update.await('UPDATE rp_characters SET phone_model = ?, phone_battery = 100 WHERE citizenid = ?', { modelKey, citizenid })
    MySQL.insert.await('INSERT INTO rp_inventory_extra (citizenid, item, amount) VALUES (?, ?, 1) ON DUPLICATE KEY UPDATE amount = amount + 1',
        { citizenid, 'handy_' .. modelKey })
    pcall(function() exports.ox_inventory:AddItem(src, 'handy_' .. modelKey, 1) end)
    log('handy', citizenid, 'Handy gekauft: ' .. model.label .. ' fuer ' .. price .. ' Euro')
    notify(src, 'Neues Handy: ' .. model.label .. ' (' .. model.color .. ', ' .. model.storage_gb
        .. ' GB, Klingelton ' .. model.ringtone_name .. '). Altes Handy mit ' .. tradein .. ' Euro angerechnet.', 'success')
    sendPhone(src)
end)


local function newSimNumber(provider)
    local prefixes = {}
    for pre in tostring(provider.prefixes or '0151'):gmatch('[^,]+') do prefixes[#prefixes + 1] = pre end
    for _ = 1, 60 do
        local number = prefixes[math.random(#prefixes)] .. tostring(math.random(1000000, 9999999))
        local exists = MySQL.single.await('SELECT citizenid FROM rp_player_sims WHERE number = ?', { number })
        local charExists = MySQL.single.await('SELECT citizenid FROM rp_characters WHERE phone = ?', { number })
        if not exists and not charExists then return number end
    end
    return nil
end
RegisterNetEvent('handy:buySim', function(planKey, payKind, keepNumber)
    local src = source; local citizenid = cid(src); if not citizenid then return end
    local shop = Config.PhoneShop
    if shop and not near(src, shop.x, shop.y, shop.z, 8.0) then
        notify(src, 'SIM nur im Handyladen Eisenach.', 'error') return
    end
    local plan = MySQL.single.await([[SELECT p.*, pr.name AS provider_name, pr.prefixes
        FROM rp_sim_plans p JOIN rp_sim_providers pr ON pr.provider_key = p.provider_key
        WHERE p.plan_key = ? AND p.active = 1]], { planKey })
    if not plan then notify(src, 'Tarif nicht gefunden.', 'error') return end
    local current = playerSim(citizenid)
    if current and current.plan_key == planKey and current.status == 'aktiv' then
        notify(src, 'Diesen Tarif hast du schon.', 'warning') return
    end
    local kind = payKind == 'cash' and 'cash' or 'balance'
    local upfront = plan.type == 'prepaid' and tonumber(plan.price) or tonumber(plan.price) + tonumber(plan.monthly_price)
    if upfront > 0 and not removeMoney(citizenid, kind, upfront, 'SIM: ' .. plan.label) then
        notify(src, 'Nicht genug ' .. (kind == 'cash' and 'Bargeld' or 'Guthaben') .. ': ' .. upfront .. ' Euro.', 'error')
        return
    end
    local number = current and keepNumber ~= false and current.number or nil
    if not number then
        number = newSimNumber(plan)
        if not number then
            if upfront > 0 then addMoney(citizenid, kind, upfront, 'SIM Rueckerstattung') end
            notify(src, 'Keine freie Rufnummer gefunden, Geld zurueck.', 'error') return
        end
    end
    local billingDays = settingNumber('sim_billing_days', 30)
    if plan.type == 'vertrag' then
        MySQL.insert.await([[INSERT INTO rp_player_sims
            (citizenid, provider_key, plan_key, number, credit, data_used_mb, minutes_used, sms_used,
             status, warnings, next_billing_at, contract_end_at, cancel_at, last_billing_at)
            VALUES (?, ?, ?, ?, 0, 0, 0, 0, 'aktiv', 0,
             DATE_ADD(CURRENT_TIMESTAMP, INTERVAL ? DAY),
             DATE_ADD(CURRENT_TIMESTAMP, INTERVAL ? MONTH), NULL, CURRENT_TIMESTAMP)
            ON DUPLICATE KEY UPDATE provider_key = VALUES(provider_key), plan_key = VALUES(plan_key),
             number = VALUES(number), credit = 0, data_used_mb = 0, minutes_used = 0, sms_used = 0,
             status = 'aktiv', warnings = 0, next_billing_at = VALUES(next_billing_at),
             contract_end_at = VALUES(contract_end_at), cancel_at = NULL,
             last_billing_at = CURRENT_TIMESTAMP]],
            { citizenid, plan.provider_key, planKey, number, billingDays, plan.min_term_months })
    else
        MySQL.insert.await([[INSERT INTO rp_player_sims
            (citizenid, provider_key, plan_key, number, credit, data_used_mb, minutes_used, sms_used, status)
            VALUES (?, ?, ?, ?, ?, 0, 0, 0, 'aktiv')
            ON DUPLICATE KEY UPDATE provider_key = VALUES(provider_key), plan_key = VALUES(plan_key),
             number = VALUES(number), credit = credit + VALUES(credit), data_used_mb = 0,
             minutes_used = 0, sms_used = 0, status = 'aktiv', warnings = 0,
             next_billing_at = NULL, contract_end_at = NULL, cancel_at = NULL]],
            { citizenid, plan.provider_key, planKey, number, tonumber(plan.credit) or 0 })
    end
    MySQL.update.await('UPDATE rp_characters SET phone = ? WHERE citizenid = ?', { number, citizenid })
    log('sim', citizenid, 'SIM ' .. plan.label .. ' Nummer ' .. number)
    notify(src, 'SIM aktiv: ' .. plan.provider_name .. ' ' .. plan.label .. ', Rufnummer ' .. number
        .. (current and keepNumber ~= false and ' (Nummer mitgenommen)' or '') .. '.', 'success')
    sendPhone(src)
end)
RegisterNetEvent('handy:topupSim', function(amount, payKind)
    local src = source; local citizenid = cid(src); if not citizenid then return end
    local shop = Config.PhoneShop
    if shop and not near(src, shop.x, shop.y, shop.z, 8.0) then
        notify(src, 'Aufladen nur im Handyladen Eisenach.', 'error') return
    end
    amount = tonumber(amount) or 0
    local allowed = { [10] = true, [20] = true, [50] = true }
    if not allowed[amount] then notify(src, 'Aufladen geht mit 10, 20 oder 50 Euro.', 'error') return end
    local sim = playerSim(citizenid)
    if not sim or sim.plan_type ~= 'prepaid' then notify(src, 'Du hast keinen Prepaid-Tarif.', 'error') return end
    local kind = payKind == 'cash' and 'cash' or 'balance'
    if not removeMoney(citizenid, kind, amount, 'Prepaid-Aufladung') then
        notify(src, 'Nicht genug Geld.', 'error') return
    end
    MySQL.update.await("UPDATE rp_player_sims SET credit = credit + ?, status = 'aktiv' WHERE citizenid = ?", { amount, citizenid })
    notify(src, 'Prepaid aufgeladen: +' .. amount .. ' Euro Guthaben.', 'success')
    sendPhone(src)
end)
RegisterCommand('sim', function(src, args)
    local citizenid = cid(src); if not citizenid then return end
    local sim = simPayload(citizenid)
    if args[1] == 'kuendigen' then
        local row = playerSim(citizenid)
        if not row then notify(src, 'Keine SIM vorhanden.', 'error') return end
        if row.plan_type == 'vertrag' then
            MySQL.update.await('UPDATE rp_player_sims SET cancel_at = contract_end_at WHERE citizenid = ?', { citizenid })
            notify(src, 'Vertrag gekuendigt zum Laufzeitende: ' .. tostring(row.contract_end_at), 'success')
        else
            MySQL.update.await("UPDATE rp_player_sims SET status = 'gekuendigt' WHERE citizenid = ?", { citizenid })
            notify(src, 'Prepaid-SIM gekuendigt. Notruf 110/112 geht weiterhin.', 'success')
        end
        return
    end
    if not sim then notify(src, 'Keine SIM. Im Handyladen kaufen: /handyladen', 'warning') return end
    notify(src, ('SIM: %s %s (%s) | Nummer %s | %s | Empfang %s%%'):format(
        sim.provider, sim.plan, sim.type, sim.number,
        sim.type == 'prepaid' and ('Guthaben ' .. string.format('%.2f Euro', sim.credit))
            or ('Monatlich ' .. string.format('%.2f Euro', sim.monthlyPrice)),
        sim.networkQuality))
end, false)
-- Vertrag: monatliche Abbuchung, Mahnung/Sperrung bei fehlendem Geld
CreateThread(function()
    while true do
        Wait(3600000)
        local ok, rows = pcall(function()
            return MySQL.query.await([[SELECT s.citizenid, s.plan_key, s.cancel_at, p.monthly_price, p.label
                FROM rp_player_sims s JOIN rp_sim_plans p ON p.plan_key = s.plan_key
                WHERE p.type = 'vertrag' AND s.status IN ('aktiv', 'gesperrt')
                  AND s.next_billing_at IS NOT NULL AND s.next_billing_at <= CURRENT_TIMESTAMP]]) or {}
        end)
        if ok then
            for _, r in ipairs(rows) do
                if r.cancel_at then
                    MySQL.update.await("UPDATE rp_player_sims SET status = 'gekuendigt' WHERE citizenid = ?", { r.citizenid })
                elseif removeMoney(r.citizenid, 'balance', tonumber(r.monthly_price), 'SIM-Vertrag: ' .. r.label) then
                    MySQL.update.await([[UPDATE rp_player_sims SET status = 'aktiv', warnings = 0,
                        data_used_mb = 0, minutes_used = 0, sms_used = 0, last_billing_at = CURRENT_TIMESTAMP,
                        next_billing_at = DATE_ADD(CURRENT_TIMESTAMP, INTERVAL ? DAY)
                        WHERE citizenid = ?]], { settingNumber('sim_billing_days', 30), r.citizenid })
                else
                    MySQL.update.await([[UPDATE rp_player_sims SET status = 'gesperrt', warnings = warnings + 1,
                        next_billing_at = DATE_ADD(CURRENT_TIMESTAMP, INTERVAL 1 DAY)
                        WHERE citizenid = ?]], { r.citizenid })
                    log('sim', r.citizenid, 'Vertrag nicht bezahlt, SIM gesperrt: ' .. r.label)
                end
            end
        end
    end
end)

RegisterCommand('sms', function(src, args)
    local citizenid = cid(src); local target = tonumber(args[1]) or 0; local tc = cid(target)
    table.remove(args, 1); local text = table.concat(args, ' ')
    if not citizenid or not tc or text == '' or #text > 300 then notify(src, '/sms ID TEXT', 'error') return end
    local simOk, simReason = canUsePhone(citizenid, 'sms')
    if not simOk then notify(src, simReason, 'error') return end
    if not cooldown(src, 'sms', 3) then notify(src, 'Bitte kurz warten.', 'warning') return end
    MySQL.insert.await('INSERT INTO rp_phone_messages (from_citizenid, to_citizenid, message) VALUES (?, ?, ?)', { citizenid, tc, text })
    chargeSim(citizenid, 'sms', 0)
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


-- v13 Handy-Notizblock (SQL): eigene Notizen, nur fuer den Charakter sichtbar
RegisterCommand('notizblock', function(src, args)
    local citizenid = cid(src); if not citizenid then return end
    if args[1] == 'neu' then
        local text = table.concat(args, ' ', 2):sub(1, 500)
        if #text < 2 then notify(src, '/notizblock neu TEXT', 'error') return end
        MySQL.insert.await('INSERT INTO rp_phone_notes (citizenid, text) VALUES (?, ?)', { citizenid, text })
        notify(src, 'Notiz gespeichert.', 'success')
    elseif args[1] == 'loeschen' and tonumber(args[2]) then
        local changed = MySQL.update.await('DELETE FROM rp_phone_notes WHERE id = ? AND citizenid = ?', { tonumber(args[2]), citizenid })
        notify(src, changed and changed > 0 and 'Notiz geloescht.' or 'Notiz nicht gefunden.', changed and changed > 0 and 'success' or 'error')
    else
        local rows = MySQL.query.await('SELECT id, text FROM rp_phone_notes WHERE citizenid = ? ORDER BY id DESC LIMIT 10', { citizenid }) or {}
        if #rows == 0 then notify(src, 'Keine Notizen. Neu: /notizblock neu TEXT') return end
        for _, r in ipairs(rows) do notify(src, '#' .. r.id .. ' ' .. r.text) end
    end
end, false)
