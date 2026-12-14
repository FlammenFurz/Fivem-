-- Eisenach RP v25 Energie Plus: Stadtwerke-Job (jobcenter), Strom/
-- Wasser/Gas-Vertraege, Zaehlerstand, Abschlag, Solar, Stoerungen
-- werden von Stadtwerke-Spielern im Dienst behoben (kein NPC).
-- Alles SQL, serverseitig geprueft, nur Spielgeld, 100% Selfmade.
local TITLE = 'Energie Eisenach RP'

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
local function charName(c)
    if not c then return '?' end
    local r = MySQL.single.await(
        'SELECT firstname, lastname FROM rp_characters WHERE citizenid = ?', { c })
    if r then return ((r.firstname or '?') .. ' ' .. (r.lastname or '')):gsub('%s+$', '') end
    return c
end
local function jobOf(src)
    local c = cid(src)
    local ch = c and MySQL.single.await(
        'SELECT job, job_grade FROM rp_characters WHERE citizenid = ?', { c })
    return ch and ch.job or 'arbeitslos', ch and tonumber(ch.job_grade) or 0
end
local function isStadtwerkeOnDuty(src)
    local c = cid(src)
    if not c or jobOf(src) ~= 'stadtwerke' then return false end
    local pj = MySQL.single.await(
        'SELECT on_duty FROM rp_player_jobs WHERE citizenid = ? AND job = ?', { c, 'stadtwerke' })
    return pj ~= nil and tonumber(pj.on_duty) == 1
end
local function srcOf(c)
    for _, s in ipairs(GetPlayers()) do
        local src = tonumber(s)
        if src and cid(src) == c then return src end
    end
    return nil
end
local function workersOnDuty()
    local out = {}
    for _, s in ipairs(GetPlayers()) do
        local src = tonumber(s)
        if src and isStadtwerkeOnDuty(src) then out[#out + 1] = src end
    end
    return out
end
local function nearestPlace(src)
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then return nil end
    local pos = GetEntityCoords(ped)
    local rows = MySQL.query.await(
        'SELECT * FROM rp_energy_places WHERE active = 1 ORDER BY sort_order') or {}
    local best, bestDist = nil, nil
    for _, r in ipairs(rows) do
        local dist = #(pos - vector3(tonumber(r.x) or 0.0, tonumber(r.y) or 0.0, tonumber(r.z) or 0.0))
        if not bestDist or dist < bestDist then best, bestDist = r, dist end
    end
    if best and bestDist <= (tonumber(best.radius) or setting('energie_place_distance', 25)) then
        return best
    end
    return nil
end
local function requirePlace(src)
    local place = nearestPlace(src)
    if not place then
        notify(src, 'Das geht nur an den Stadtwerken Eisenach/Gotha.', 'error')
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
        notify(src, ('Nicht genug Bargeld. Betrag: %d Euro Spielgeld.'):format(fee), 'error')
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
local function giveItem(src, item)
    if not item or item == '' then return true end
    -- Gewichtsbeschraenkung Inventar (v24) respektieren.
    local okCarry, can = pcall(function() return exports.inventar:CanCarry(src, item, 1) end)
    if okCarry and can == false then return false end
    local ok, result = pcall(function() return exports.ox_inventory:AddItem(src, item, 1) end)
    return ok and result ~= false
end
local function addLog(c, action, detail, amount)
    return MySQL.insert.await([[
        INSERT INTO rp_energy_log (citizenid, action, detail, amount)
        VALUES (?, ?, ?, ?)]], { c, action, detail or '', amount or 0 })
end
local function cooldownDaysLeft(c, action, days)
    days = math.max(0, math.floor(tonumber(days) or 0))
    if days <= 0 then return 0 end
    local last = MySQL.single.await([[
        SELECT TIMESTAMPDIFF(DAY, MAX(created_at), NOW()) AS d
        FROM rp_energy_log WHERE citizenid = ? AND action = ?]], { c, action })
    if last and last.d and tonumber(last.d) < days then
        return days - tonumber(last.d)
    end
    return 0
end
local function factionAdd(amount)
    amount = math.floor(tonumber(amount) or 0)
    if amount == 0 then return end
    MySQL.insert.await([[
        INSERT INTO rp_energy_balance (faction_key, balance) VALUES ('stadtwerke', ?)
        ON DUPLICATE KEY UPDATE balance = balance + VALUES(balance)]], { amount })
end
local function showMenu(src)
    local place = nearestPlace(src)
    TriggerClientEvent('energie_plus:menu', src, {
        place = place and place.label or 'Eisenach / Gotha',
        near = place ~= nil,
    })
end

RegisterCommand('energie', function(src) showMenu(src) end, false)
RegisterCommand('stadtwerke', function(src) showMenu(src) end, false)

RegisterCommand('stromvertrag', function(src, args)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    local place = requirePlace(src)
    if not place then return end
    local key = args and args[1] and tostring(args[1]):lower() or nil
    if not key then
        local rows = MySQL.query.await(
            'SELECT * FROM rp_energy_tariffs WHERE active = 1 ORDER BY sort_order') or {}
        for _, r in ipairs(rows) do
            notify(src, ('Tarif %s: %s, Anschluss %d Euro, Abschlag %d Euro/Monat. Abschliessen: /stromvertrag %s')
                :format(r.tariff_key, r.label, r.connection_fee, r.monthly_fee, r.tariff_key))
        end
        return
    end
    local tariff = MySQL.single.await(
        'SELECT * FROM rp_energy_tariffs WHERE tariff_key = ? AND active = 1', { key })
    if not tariff then notify(src, 'Tarif nicht gefunden. Liste: /stromvertrag', 'error') return end
    local existing = MySQL.single.await([[
        SELECT id FROM rp_energy_contracts
        WHERE citizenid = ? AND tariff_key = ? AND status = 'aktiv']], { c, key })
    if existing then
        notify(src, ('Du hast schon einen aktiven %s-Vertrag (#%d).'):format(tariff.label, existing.id), 'error')
        return
    end
    local maxContracts = math.max(1, math.floor(setting('energie_max_contracts', 4)))
    local count = MySQL.single.await([[
        SELECT COUNT(*) AS n FROM rp_energy_contracts
        WHERE citizenid = ? AND status = 'aktiv']], { c })
    if count and tonumber(count.n) >= maxContracts then
        notify(src, ('Maximal %d aktive Vertraege.'):format(maxContracts), 'error') return
    end
    if not payFee(src, c, tariff.connection_fee, 'energie_anschluss_' .. key) then return end
    local id = MySQL.insert.await([[
        INSERT INTO rp_energy_contracts
            (citizenid, tariff_key, status, meter_reading, place_label)
        VALUES (?, ?, 'aktiv', 0, ?)]], { c, key, place.label })
    if not id then
        refund(c, tariff.connection_fee, 'energie_anschluss_refund')
        notify(src, 'Vertrag konnte nicht angelegt werden, Gebuehr zurueck.', 'error') return
    end
    factionAdd(tariff.connection_fee)
    giveItem(src, 'energie_vertrag')
    giveItem(src, 'zaehlerkarte')
    addLog(c, 'vertrag', key, tariff.connection_fee)
    notify(src, ('Vertrag #%d abgeschlossen: %s (%s). Zaehlerstand: /zaehlerstand %s, Abschlag: /abschlag')
        :format(id, tariff.label, place.label, key), 'success')
end, false)

RegisterCommand('meinevertraege', function(src)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    local rows = MySQL.query.await([[
        SELECT v.id, v.tariff_key, v.status, v.meter_reading,
               t.label, t.monthly_fee
        FROM rp_energy_contracts v
        LEFT JOIN rp_energy_tariffs t ON t.tariff_key = v.tariff_key
        WHERE v.citizenid = ? ORDER BY v.id DESC LIMIT 20]], { c }) or {}
    TriggerClientEvent('energie_plus:contracts', src, rows)
end, false)

RegisterCommand('vertragkuendigen', function(src, args)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    local id = args and tonumber(args[1]) or nil
    if not id then notify(src, 'Bitte Vertrags-ID angeben: /vertragkuendigen ID', 'error') return end
    local changed = MySQL.update.await([[
        UPDATE rp_energy_contracts SET status = 'gekuendigt'
        WHERE id = ? AND citizenid = ? AND status = 'aktiv']], { id, c })
    if not changed or changed == 0 then
        notify(src, 'Kein aktiver Vertrag mit dieser ID.', 'error') return
    end
    addLog(c, 'kuendigung', tostring(id), 0)
    notify(src, ('Vertrag #%d gekuendigt.'):format(id), 'success')
end, false)

RegisterCommand('zaehlerstand', function(src, args)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    local key = args and args[1] and tostring(args[1]):lower() or 'strom'
    local contract = MySQL.single.await([[
        SELECT v.*, t.label, t.unit_label FROM rp_energy_contracts v
        LEFT JOIN rp_energy_tariffs t ON t.tariff_key = v.tariff_key
        WHERE v.citizenid = ? AND v.tariff_key = ? AND v.status = 'aktiv']], { c, key })
    if not contract then
        notify(src, ('Kein aktiver %s-Vertrag. Abschliessen: /stromvertrag %s'):format(key, key), 'error')
        return
    end
    local left = cooldownDaysLeft(c, 'zaehler_' .. key, setting('energie_meter_cooldown_days', 1))
    if left > 0 then
        notify(src, ('Zaehlerstand schon gemeldet. Naechste Meldung in %d Tag(en).'):format(left), 'error')
        return
    end
    local minUse = math.max(1, math.floor(setting('energie_usage_min', 40)))
    local maxUse = math.max(minUse, math.floor(setting('energie_usage_max', 220)))
    local usage = math.random(minUse, maxUse)
    local newReading = math.floor(tonumber(contract.meter_reading) or 0) + usage
    MySQL.update.await(
        'UPDATE rp_energy_contracts SET meter_reading = ? WHERE id = ?', { newReading, contract.id })
    addLog(c, 'zaehler_' .. key, tostring(newReading), usage)
    notify(src, ('Zaehlerstand %s: %d %s (+%d). Abschlag zahlen: /abschlag')
        :format(contract.label or key, newReading, contract.unit_label or 'kWh', usage), 'success')
end, false)

RegisterCommand('abschlag', function(src)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    local left = cooldownDaysLeft(c, 'abschlag', setting('energie_installment_cooldown_days', 7))
    if left > 0 then
        notify(src, ('Abschlag schon gezahlt. Naechster in %d Tag(en).'):format(left), 'error') return
    end
    local row = MySQL.single.await([[
        SELECT COALESCE(SUM(t.monthly_fee), 0) AS total, COUNT(*) AS n
        FROM rp_energy_contracts v
        JOIN rp_energy_tariffs t ON t.tariff_key = v.tariff_key
        WHERE v.citizenid = ? AND v.status = 'aktiv']], { c })
    local total = row and math.floor(tonumber(row.total) or 0) or 0
    if total <= 0 then notify(src, 'Kein aktiver Vertrag. /stromvertrag', 'error') return end
    if not payFee(src, c, total, 'energie_abschlag') then return end
    factionAdd(total)
    addLog(c, 'abschlag', tostring(row.n) .. ' Vertraege', total)
    notify(src, ('Abschlag gezahlt: %d Euro Spielgeld fuer %d Vertrag/Vertraege.')
        :format(total, tonumber(row.n) or 0), 'success')
end, false)

RegisterCommand('solar', function(src)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    local place = requirePlace(src)
    if not place then return end
    local existing = MySQL.single.await([[
        SELECT id FROM rp_energy_contracts
        WHERE citizenid = ? AND tariff_key = 'solar' AND status = 'aktiv']], { c })
    if existing then
        notify(src, 'Solaranlage schon installiert. Ertrag: /solarertrag', 'inform') return
    end
    local fee = math.max(0, math.floor(setting('energie_solar_install_fee', 2500)))
    if not payFee(src, c, fee, 'energie_solar_install') then return end
    local id = MySQL.insert.await([[
        INSERT INTO rp_energy_contracts
            (citizenid, tariff_key, status, meter_reading, place_label)
        VALUES (?, 'solar', 'aktiv', 0, ?)]], { c, place.label })
    if not id then
        refund(c, fee, 'energie_solar_refund')
        notify(src, 'Solaranlage konnte nicht installiert werden, Gebuehr zurueck.', 'error') return
    end
    factionAdd(fee)
    giveItem(src, 'solarmodul')
    addLog(c, 'solar_install', place.label, fee)
    notify(src, ('Solaranlage installiert (%d Euro Spielgeld). Ertrag abholen: /solarertrag')
        :format(fee), 'success')
end, false)

RegisterCommand('solarertrag', function(src)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    local contract = MySQL.single.await([[
        SELECT id FROM rp_energy_contracts
        WHERE citizenid = ? AND tariff_key = 'solar' AND status = 'aktiv']], { c })
    if not contract then notify(src, 'Keine Solaranlage. Installieren: /solar', 'error') return end
    local left = cooldownDaysLeft(c, 'solar_ertrag', setting('energie_solar_cooldown_days', 1))
    if left > 0 then
        notify(src, ('Solarertrag schon abgeholt. Naechster in %d Tag(en).'):format(left), 'error') return
    end
    local minPay = math.max(1, math.floor(setting('energie_solar_payout_min', 25)))
    local maxPay = math.max(minPay, math.floor(setting('energie_solar_payout_max', 90)))
    local amount = payout(c, math.random(minPay, maxPay), 'energie_solar_ertrag')
    addLog(c, 'solar_ertrag', 'Einspeisung', amount)
    notify(src, ('Solarertrag eingespeist: %d Euro Spielgeld.'):format(amount), 'success')
end, false)

RegisterCommand('stoerungmelden', function(src, args)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    local text = args and table.concat(args, ' ') or ''
    if text == '' then
        notify(src, 'Bitte Stoerung beschreiben: /stoerungmelden TEXT', 'error') return
    end
    local left = cooldownDaysLeft(c, 'stoerung', setting('energie_ticket_cooldown_days', 0))
    if left > 0 then notify(src, 'Stoerung schon gemeldet, bitte warten.', 'error') return end
    local maxOpen = math.max(1, math.floor(setting('energie_ticket_max_open', 2)))
    local open = MySQL.single.await([[
        SELECT COUNT(*) AS n FROM rp_energy_tickets
        WHERE citizenid = ? AND status IN ('offen', 'angenommen')]], { c })
    if open and tonumber(open.n) >= maxOpen then
        notify(src, ('Maximal %d offene Stoerungen.'):format(maxOpen), 'error') return
    end
    local ped = GetPlayerPed(src)
    local pos = ped ~= 0 and GetEntityCoords(ped) or vector3(0.0, 0.0, 0.0)
    local id = MySQL.insert.await([[
        INSERT INTO rp_energy_tickets
            (citizenid, description, status, x, y, z)
        VALUES (?, ?, 'offen', ?, ?, ?)]], { c, text:sub(1, 255), pos.x, pos.y, pos.z })
    local callId = MySQL.insert.await([[
        INSERT INTO rp_dispatch_calls
            (agency, caller_citizenid, description, priority, x, y, z, status)
        VALUES ('stadtwerke', ?, ?, 2, ?, ?, ?, 'offen')]],
        { c, ('Energie-Stoerung #%d: %s'):format(id or 0, text:sub(1, 180)), pos.x, pos.y, pos.z })
    if id and callId then
        MySQL.update.await('UPDATE rp_energy_tickets SET dispatch_call_id = ? WHERE id = ?',
            { callId, id })
    end
    giveItem(src, 'stoerungszettel')
    addLog(c, 'stoerung', text:sub(1, 120), 0)
    local workers = workersOnDuty()
    for _, workerSrc in ipairs(workers) do
        notify(workerSrc, ('Neue Energie-Stoerung #%d von %s: %s. Queue: /energiequeue')
            :format(id or 0, charName(c), text:sub(1, 120)), 'inform')
    end
    if #workers == 0 then
        notify(src, ('Stoerung #%d gemeldet. Kein Stadtwerke-Spieler im Dienst, Ticket bleibt in der Warteschlange.')
            :format(id or 0), 'inform')
    else
        notify(src, ('Stoerung #%d gemeldet, Stadtwerke im Dienst wurden informiert.'):format(id or 0), 'success')
    end
end, false)

RegisterCommand('energiequeue', function(src)
    if not isStadtwerkeOnDuty(src) then
        notify(src, 'Nur Stadtwerke-Spieler im Dienst. Job: /jobcenter, Dienst: /dienst', 'error') return
    end
    local rows = MySQL.query.await([[
        SELECT id, citizenid, description, status FROM rp_energy_tickets
        WHERE status IN ('offen', 'angenommen') ORDER BY id ASC LIMIT 20]]) or {}
    for _, r in ipairs(rows) do r.customer_name = charName(r.citizenid) end
    TriggerClientEvent('energie_plus:queue', src, rows)
end, false)

RegisterCommand('stoerungannehmen', function(src, args)
    local c = cid(src)
    if not isStadtwerkeOnDuty(src) then
        notify(src, 'Nur Stadtwerke-Spieler im Dienst.', 'error') return
    end
    local id = args and tonumber(args[1]) or nil
    if not id then notify(src, 'Bitte Ticket-ID angeben: /stoerungannehmen ID', 'error') return end
    local changed = MySQL.update.await([[
        UPDATE rp_energy_tickets
        SET status = 'angenommen', worker_citizenid = ?, accepted_at = NOW()
        WHERE id = ? AND status = 'offen']], { c, id })
    if not changed or changed == 0 then
        notify(src, 'Keine offene Stoerung mit dieser ID.', 'error') return
    end
    local ticket = MySQL.single.await(
        'SELECT citizenid FROM rp_energy_tickets WHERE id = ?', { id })
    local customerSrc = ticket and srcOf(ticket.citizenid) or nil
    if customerSrc then
        notify(customerSrc, ('Stadtwerke hat deine Stoerung #%d angenommen und kommt vor Ort.'):format(id), 'success')
    end
    notify(src, ('Stoerung #%d angenommen. Vor Ort beheben: /stoerungbeheben %d'):format(id, id), 'success')
end, false)

RegisterCommand('stoerungbeheben', function(src, args)
    local c = cid(src)
    if not isStadtwerkeOnDuty(src) then
        notify(src, 'Nur Stadtwerke-Spieler im Dienst.', 'error') return
    end
    local id = args and tonumber(args[1]) or nil
    if not id then notify(src, 'Bitte Ticket-ID angeben: /stoerungbeheben ID', 'error') return end
    local ticket = MySQL.single.await([[
        SELECT * FROM rp_energy_tickets
        WHERE id = ? AND status IN ('offen', 'angenommen')]], { id })
    if not ticket then notify(src, 'Keine offene Stoerung mit dieser ID.', 'error') return end
    if ticket.worker_citizenid and ticket.worker_citizenid ~= c then
        notify(src, 'Diese Stoerung hat ein anderer Stadtwerke-Spieler angenommen.', 'error') return
    end
    local ped = GetPlayerPed(src)
    local pos = ped ~= 0 and GetEntityCoords(ped) or vector3(0.0, 0.0, 0.0)
    local dist = #(pos - vector3(tonumber(ticket.x) or 0.0, tonumber(ticket.y) or 0.0,
        tonumber(ticket.z) or 0.0))
    local maxDist = setting('energie_repair_distance', 25)
    if dist > maxDist then
        notify(src, ('Du musst vor Ort sein (%.0f m entfernt, max. %.0f m).'):format(dist, maxDist), 'error')
        return
    end
    local changed = MySQL.update.await([[
        UPDATE rp_energy_tickets
        SET status = 'behoben', worker_citizenid = ?, completed_at = NOW()
        WHERE id = ? AND status IN ('offen', 'angenommen')]], { c, id })
    if not changed or changed == 0 then
        notify(src, 'Stoerung wurde schon behoben.', 'error') return
    end
    if ticket.dispatch_call_id then
        MySQL.update.await(
            "UPDATE rp_dispatch_calls SET status = 'erledigt' WHERE id = ?",
            { ticket.dispatch_call_id })
    end
    local reward = math.max(0, math.floor(setting('energie_repair_reward', 120)))
    local sharePercent = math.min(100, math.max(0,
        math.floor(setting('energie_worker_share_percent', 40))))
    local workerAmount = payout(c, math.floor(reward * sharePercent / 100), 'energie_stoerung_behoben')
    factionAdd(reward - workerAmount)
    giveItem(src, 'stadtwerke_ausweis')
    addLog(c, 'stoerung_behoben', tostring(id), workerAmount)
    local customerSrc = srcOf(ticket.citizenid)
    if customerSrc then
        notify(customerSrc, ('Deine Energie-Stoerung #%d wurde von den Stadtwerken behoben.'):format(id), 'success')
    end
    notify(src, ('Stoerung #%d behoben. Anteil: %d Euro Spielgeld, Rest Stadtwerke-Konto.')
        :format(id, workerAmount), 'success')
end, false)

RegisterCommand('energiebilanz', function(src)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    local contracts = MySQL.single.await([[
        SELECT COUNT(*) AS n FROM rp_energy_contracts
        WHERE citizenid = ? AND status = 'aktiv']], { c })
    local paid = MySQL.single.await([[
        SELECT COALESCE(SUM(amount), 0) AS total FROM rp_energy_log
        WHERE citizenid = ? AND action IN ('vertrag', 'abschlag', 'solar_install')]], { c })
    local earned = MySQL.single.await([[
        SELECT COALESCE(SUM(amount), 0) AS total FROM rp_energy_log
        WHERE citizenid = ? AND action IN ('solar_ertrag', 'stoerung_behoben')]], { c })
    notify(src, ('Energiebilanz: %d aktive Vertraege, gezahlt %d Euro, verdient %d Euro Spielgeld. Vertraege: /meinevertraege')
        :format(contracts and tonumber(contracts.n) or 0,
            paid and tonumber(paid.total) or 0,
            earned and tonumber(earned.total) or 0))
    if jobOf(src) == 'stadtwerke' then
        local balance = MySQL.single.await(
            "SELECT balance FROM rp_energy_balance WHERE faction_key = 'stadtwerke'")
        notify(src, ('Stadtwerke-Konto: %d Euro Spielgeld. Queue: /energiequeue')
            :format(balance and tonumber(balance.balance) or 0))
    end
end, false)
