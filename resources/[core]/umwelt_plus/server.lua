-- Eisenach RP v24 Umwelt Plus: Pfand, Sammeln, Recyclinghof,
-- Sperrmuell, Stadtputz, Muellmeldung. Alles SQL, serverseitig
-- geprueft, Auszahlung nur Spielgeld, 100% Selfmade.
local TITLE = 'Umwelt Eisenach RP'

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
local function nearestPlace(src, kind)
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then return nil end
    local pos = GetEntityCoords(ped)
    local rows
    if kind then
        rows = MySQL.query.await(
            'SELECT * FROM rp_umwelt_places WHERE active = 1 AND place_kind = ? ORDER BY sort_order',
            { kind }) or {}
    else
        rows = MySQL.query.await(
            'SELECT * FROM rp_umwelt_places WHERE active = 1 ORDER BY sort_order') or {}
    end
    local best, bestDist = nil, nil
    for _, r in ipairs(rows) do
        local dist = #(pos - vector3(tonumber(r.x) or 0.0, tonumber(r.y) or 0.0, tonumber(r.z) or 0.0))
        if not bestDist or dist < bestDist then best, bestDist = r, dist end
    end
    if best and bestDist <= (tonumber(best.radius) or setting('umwelt_place_distance', 25)) then
        return best, bestDist
    end
    return nil, bestDist
end
local function requirePlace(src, kind, label)
    local place = nearestPlace(src, kind)
    if not place then
        notify(src, ('Das geht nur an: %s (Eisenach/Gotha).'):format(label), 'error')
        return nil
    end
    return place
end
local function payFee(src, c, fee, reason)
    fee = math.max(0, math.floor(tonumber(fee) or 0))
    if fee <= 0 then return true end
    local ok, removed = pcall(function()
        return exports.core:RemoveMoney(c, 'cash', fee, reason)
    end)
    if not ok or not removed then
        notify(src, ('Nicht genug Bargeld. Gebuehr: %d Euro Spielgeld.'):format(fee), 'error')
        return false
    end
    return true
end
local function refund(c, fee, reason)
    fee = math.max(0, math.floor(tonumber(fee) or 0))
    if fee > 0 then
        pcall(function() return exports.core:AddMoney(c, 'cash', fee, reason) end)
    end
end
local function payout(c, amount, reason)
    amount = math.max(0, math.floor(tonumber(amount) or 0))
    if amount > 0 then
        pcall(function() return exports.core:AddMoney(c, 'cash', amount, reason) end)
    end
    return amount
end
local function itemCount(src, item)
    local ok, count = pcall(function() return exports.ox_inventory:Search(src, 'count', item) end)
    if ok and tonumber(count) then return math.floor(tonumber(count)) end
    return 0
end
local function giveItem(src, item, amount)
    local ok, result = pcall(function()
        return exports.ox_inventory:AddItem(src, item, amount or 1)
    end)
    return ok and result ~= false
end
local function takeItem(src, item, amount)
    local ok, result = pcall(function()
        return exports.ox_inventory:RemoveItem(src, item, amount or 1)
    end)
    return ok and result ~= false
end
local function addLog(c, action, itemKey, amount, earned, placeLabel)
    return MySQL.insert.await([[
        INSERT INTO rp_umwelt_log (citizenid, action, item_key, amount, earned, place_label)
        VALUES (?, ?, ?, ?, ?, ?)]],
        { c, action, itemKey or '', amount or 0, earned or 0, placeLabel or '' })
end
local function cooldownLeft(c, action, minutes)
    minutes = math.max(0, math.floor(tonumber(minutes) or 0))
    if minutes <= 0 then return 0 end
    local last = MySQL.single.await([[
        SELECT TIMESTAMPDIFF(MINUTE, MAX(created_at), NOW()) AS mins
        FROM rp_umwelt_log WHERE citizenid = ? AND action = ?]], { c, action })
    if last and last.mins and tonumber(last.mins) < minutes then
        return minutes - tonumber(last.mins)
    end
    return 0
end
local function showMenu(src)
    local place = nearestPlace(src)
    TriggerClientEvent('umwelt_plus:menu', src, {
        place = place and place.label or 'Eisenach / Gotha',
        near = place ~= nil,
    })
end

RegisterCommand('umwelt', function(src) showMenu(src) end, false)

RegisterCommand('sammeln', function(src)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    local place = requirePlace(src, 'sammelstelle', 'Sammelstelle Park/Bahnhof')
    if not place then return end
    local left = cooldownLeft(c, 'sammeln', setting('umwelt_collect_cooldown_minutes', 5))
    if left > 0 then
        notify(src, ('Hier ist gerade nichts mehr. Naechstes Sammeln in %d Minuten.'):format(left), 'error')
        return
    end
    local rows = MySQL.query.await(
        'SELECT * FROM rp_umwelt_materials WHERE active = 1 AND collectable = 1 ORDER BY sort_order') or {}
    if #rows == 0 then notify(src, 'Keine Wertstoffe in SQL gefunden.', 'error') return end
    local totalWeight = 0
    for _, r in ipairs(rows) do totalWeight = totalWeight + math.max(1, tonumber(r.weight) or 1) end
    local roll, picked = math.random(1, totalWeight), rows[1]
    for _, r in ipairs(rows) do
        roll = roll - math.max(1, tonumber(r.weight) or 1)
        if roll <= 0 then picked = r break end
    end
    local maxAmount = math.max(1, math.floor(setting('umwelt_collect_max_amount', 3)))
    local amount = math.random(1, maxAmount)
    if not giveItem(src, picked.item_key, amount) then
        notify(src, 'Inventar voll, nichts gesammelt.', 'error') return
    end
    addLog(c, 'sammeln', picked.item_key, amount, 0, place.label)
    notify(src, ('Gesammelt: %d x %s (%s). Pfand: /pfand, Recycling: /recycling')
        :format(amount, picked.label, place.label), 'success')
end, false)

RegisterCommand('pfand', function(src)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    local place = requirePlace(src, 'pfandautomat', 'Pfandautomat')
    if not place then return end
    local have = itemCount(src, 'pfandflasche')
    if have <= 0 then
        notify(src, 'Keine Pfandflaschen im Inventar. Sammeln: /sammeln', 'error') return
    end
    local maxTake = math.max(1, math.floor(setting('umwelt_deposit_max', 50)))
    local amount = math.min(have, maxTake)
    if not takeItem(src, 'pfandflasche', amount) then
        notify(src, 'Pfandflaschen konnten nicht abgegeben werden.', 'error') return
    end
    local perBottle = math.max(0, math.floor(setting('umwelt_deposit_value', 1)))
    local earned = payout(c, amount * perBottle, 'Umwelt Pfand')
    addLog(c, 'pfand', 'pfandflasche', amount, earned, place.label)
    notify(src, ('Pfand abgegeben: %d Flaschen, %d Euro Spielgeld (%s).')
        :format(amount, earned, place.label), 'success')
end, false)

RegisterCommand('recycling', function(src)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    local place = requirePlace(src, 'recyclinghof', 'Recyclinghof')
    if not place then return end
    local rows = MySQL.query.await([[
        SELECT * FROM rp_umwelt_materials
        WHERE active = 1 AND item_key <> 'pfandflasche' ORDER BY sort_order]]) or {}
    local sold, earned, parts = 0, 0, {}
    for _, r in ipairs(rows) do
        local have = itemCount(src, r.item_key)
        if have > 0 and takeItem(src, r.item_key, have) then
            local sum = have * math.max(0, math.floor(tonumber(r.sell_price) or 0))
            sold = sold + have
            earned = earned + sum
            parts[#parts + 1] = ('%d x %s'):format(have, r.label)
            addLog(c, 'recycling', r.item_key, have, sum, place.label)
        end
    end
    if sold <= 0 then
        notify(src, 'Nichts zum Recyceln im Inventar. Sammeln: /sammeln', 'error') return
    end
    payout(c, earned, 'Umwelt Recycling')
    giveItem(src, 'umweltpass', 1)
    notify(src, ('Recycelt: %s = %d Euro Spielgeld (%s). Bilanz: /umweltbilanz')
        :format(table.concat(parts, ', '), earned, place.label), 'success')
end, false)

local function mySperrmuell(c)
    local rows = MySQL.query.await([[
        SELECT * FROM rp_umwelt_sperrmuell
        WHERE citizenid = ? AND status = 'gebucht'
        ORDER BY pickup_at ASC LIMIT 10]], { c }) or {}
    for _, r in ipairs(rows) do r.status_label = 'gebucht' end
    return rows
end

RegisterCommand('sperrmuell', function(src, args)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    local action = args[1] and args[1]:lower() or nil
    if action == 'buchen' then
        local maxOpen = math.max(1, math.floor(setting('umwelt_sperrmuell_max_open', 1)))
        local open = MySQL.single.await([[
            SELECT COUNT(*) AS n FROM rp_umwelt_sperrmuell
            WHERE citizenid = ? AND status = 'gebucht']], { c })
        if open and tonumber(open.n) >= maxOpen then
            notify(src, ('Maximal %d offener Sperrmuell-Termin. Liste: /sperrmuell'):format(maxOpen), 'error')
            return
        end
        local fee = math.max(0, math.floor(setting('umwelt_sperrmuell_fee', 30)))
        local waitDays = math.max(1, math.floor(setting('umwelt_sperrmuell_wait_days', 3)))
        if not payFee(src, c, fee, 'Umwelt Sperrmuell') then return end
        local id = MySQL.insert.await([[
            INSERT INTO rp_umwelt_sperrmuell
                (citizenid, status, fee_paid, place_label, pickup_at)
            VALUES (?, 'gebucht', ?, 'Vor deiner Haustuer Eisenach/Gotha',
                    DATE_ADD(NOW(), INTERVAL ? DAY))]], { c, fee, waitDays })
        if not id then
            refund(c, fee, 'Umwelt Sperrmuell Rueckbuchung')
            notify(src, 'Terminbuchung fehlgeschlagen, Gebuehr zurueckgebucht.', 'error') return
        end
        addLog(c, 'sperrmuell', '', 1, 0, 'Sperrmuell-Termin')
        notify(src, ('Sperrmuell-Termin gebucht: Abholung in %d Tagen. Liste: /sperrmuell')
            :format(waitDays), 'success')
        return
    end
    if action == 'absagen' then
        local id = tonumber(args[2])
        if not id then notify(src, 'Nutzung: /sperrmuell absagen ID', 'error') return end
        local changed = MySQL.update.await([[
            UPDATE rp_umwelt_sperrmuell SET status = 'abgesagt', updated_at = NOW()
            WHERE id = ? AND citizenid = ? AND status = 'gebucht']], { id, c })
        notify(src, changed and changed > 0 and 'Sperrmuell-Termin abgesagt, Gebuehr wird nicht erstattet.'
            or 'Kein offener Termin mit dieser ID gefunden.',
            changed and changed > 0 and 'success' or 'error')
        return
    end
    TriggerClientEvent('umwelt_plus:sperrmuell', src, mySperrmuell(c))
end, false)

RegisterCommand('stadtputz', function(src)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    local place = requirePlace(src, 'sammelstelle', 'Sammelstelle Park/Bahnhof')
    if not place then return end
    local left = cooldownLeft(c, 'stadtputz', setting('umwelt_cleanup_cooldown_minutes', 60))
    if left > 0 then
        notify(src, ('Naechster Stadtputz in %d Minuten.'):format(left), 'error') return
    end
    local reward = math.max(0, math.floor(setting('umwelt_cleanup_reward', 45)))
    payout(c, reward, 'Umwelt Stadtputz')
    addLog(c, 'stadtputz', '', 1, reward, place.label)
    giveItem(src, 'umweltpass', 1)
    notify(src, ('Stadtputz fertig (%s): %d Euro Spielgeld. Bilanz: /umweltbilanz')
        :format(place.label, reward), 'success')
end, false)

RegisterCommand('umweltbilanz', function(src)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    local row = MySQL.single.await([[
        SELECT
            COALESCE(SUM(CASE WHEN action = 'sammeln' THEN amount ELSE 0 END), 0) AS collected,
            COALESCE(SUM(CASE WHEN action = 'pfand' THEN amount ELSE 0 END), 0) AS deposit,
            COALESCE(SUM(CASE WHEN action = 'recycling' THEN amount ELSE 0 END), 0) AS recycled,
            COALESCE(SUM(CASE WHEN action = 'stadtputz' THEN 1 ELSE 0 END), 0) AS cleanups,
            COALESCE(SUM(earned), 0) AS earned
        FROM rp_umwelt_log WHERE citizenid = ?]], { c }) or {}
    local collected = math.floor(tonumber(row.collected) or 0)
    local recycled = math.floor(tonumber(row.recycled) or 0)
    local cleanups = math.floor(tonumber(row.cleanups) or 0)
    local points = collected + recycled * 2 + cleanups * 10
    local level = 'Umwelt-Neuling'
    if points >= 500 then level = 'Umwelt-Profi Eisenach'
    elseif points >= 200 then level = 'Umwelt-Held'
    elseif points >= 50 then level = 'Umwelt-Freund' end
    TriggerClientEvent('umwelt_plus:bilanz', src, {
        points = points, level = level, collected = collected,
        deposit = math.floor(tonumber(row.deposit) or 0),
        recycled = recycled, cleanups = cleanups,
        earned = math.floor(tonumber(row.earned) or 0),
    })
end, false)

RegisterCommand('muellmelden', function(src, args)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    local text = table.concat(args or {}, ' ')
    if #text < 5 then
        notify(src, 'Nutzung: /muellmelden TEXT (wo liegt der Muell?)', 'error') return
    end
    local left = cooldownLeft(c, 'muellmelden', setting('umwelt_report_cooldown_minutes', 30))
    if left > 0 then
        notify(src, ('Naechste Meldung in %d Minuten.'):format(left), 'error') return
    end
    local ped = GetPlayerPed(src)
    local pos = ped and ped ~= 0 and GetEntityCoords(ped) or vector3(0.0, 0.0, 0.0)
    MySQL.insert.await([[
        INSERT INTO rp_dispatch_calls (agency, caller_citizenid, description, priority, x, y, z, status)
        VALUES ('police', ?, ?, 3, ?, ?, ?, 'offen')]],
        { c, 'Illegale Muellablagerung gemeldet: ' .. text:sub(1, 180), pos.x, pos.y, pos.z })
    addLog(c, 'muellmelden', '', 1, 0, text:sub(1, 120))
    notify(src, 'Meldung an Polizei/Ordnungsamt gesendet. Danke fuer deine Hilfe.', 'success')
end, false)
