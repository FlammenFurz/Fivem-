-- Eisenach RP v23 Gesundheit Plus: Arzttermin, Untersuchung, Impfung,
-- Blutspende, Rezept, Apotheke, Krankmeldung. Alles SQL,
-- serverseitig geprueft, Gebuehren nur Spielgeld, 100% Selfmade.
local TITLE = 'Gesundheit Eisenach RP'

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
local function nearPlayer(src, target, maxDist)
    local a, b = GetPlayerPed(src), GetPlayerPed(target)
    if not a or a == 0 or not b or b == 0 then return false end
    return #(GetEntityCoords(a) - GetEntityCoords(b)) <= (maxDist or 10.0)
end
local function nearestPlace(src, kind)
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then return nil end
    local pos = GetEntityCoords(ped)
    local rows
    if kind then
        rows = MySQL.query.await(
            'SELECT * FROM rp_health_places WHERE active = 1 AND place_kind = ? ORDER BY sort_order',
            { kind }) or {}
    else
        rows = MySQL.query.await(
            'SELECT * FROM rp_health_places WHERE active = 1 ORDER BY sort_order') or {}
    end
    local best, bestDist = nil, nil
    for _, r in ipairs(rows) do
        local dist = #(pos - vector3(tonumber(r.x) or 0.0, tonumber(r.y) or 0.0, tonumber(r.z) or 0.0))
        if not bestDist or dist < bestDist then best, bestDist = r, dist end
    end
    if best and bestDist <= (tonumber(best.radius) or setting('health_place_distance', 30)) then
        return best, bestDist
    end
    return nil, bestDist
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
local function giveItem(src, item)
    if not item or item == '' then return true end
    local ok, result = pcall(function() return exports.ox_inventory:AddItem(src, item, 1) end)
    return ok and result ~= false
end
local function addRecord(c, recordType, detail, placeLabel)
    return MySQL.insert.await([[
        INSERT INTO rp_health_records (citizenid, record_type, detail, place_label)
        VALUES (?, ?, ?, ?)]], { c, recordType, detail, placeLabel or '' })
end
local function statusLabel(status)
    local labels = {
        gebucht = 'gebucht', erledigt = 'erledigt', abgesagt = 'abgesagt',
        verfallen = 'verfallen',
    }
    return labels[status] or status or '?'
end
local function recordLabel(recordType)
    local labels = {
        untersuchung = 'Untersuchung', impfung = 'Impfung',
        blutspende = 'Blutspende', rezept = 'Rezept',
        medikament = 'Medikament', krankmeldung = 'Krankmeldung',
        termin = 'Arzttermin',
    }
    return labels[recordType] or recordType or '?'
end
local function myAppointments(c)
    local rows = MySQL.query.await([[
        SELECT a.*, s.label, s.place_label FROM rp_health_appointments a
        JOIN rp_health_services s ON s.service_key = a.service_key
        WHERE a.citizenid = ? AND a.status = 'gebucht'
        ORDER BY a.appointment_at ASC LIMIT 30]], { c }) or {}
    for _, r in ipairs(rows) do r.status_label = statusLabel(r.status) end
    return rows
end
local function myRecords(c, recordType)
    local rows
    if recordType then
        rows = MySQL.query.await([[
            SELECT * FROM rp_health_records
            WHERE citizenid = ? AND record_type = ?
            ORDER BY created_at DESC LIMIT 30]], { c, recordType }) or {}
    else
        rows = MySQL.query.await([[
            SELECT * FROM rp_health_records WHERE citizenid = ?
            ORDER BY created_at DESC LIMIT 30]], { c }) or {}
    end
    for _, r in ipairs(rows) do r.record_label = recordLabel(r.record_type) end
    return rows
end
local function showMenu(src)
    local place = nearestPlace(src)
    TriggerClientEvent('gesundheit_plus:menu', src, {
        place = place and place.label or 'Klinikum Eisenach / Gotha',
        near = place ~= nil,
    })
end
local function requireClinic(src)
    local place = nearestPlace(src, 'klinik')
    if not place then
        notify(src, 'Das geht nur am Klinikum Eisenach oder Gotha.', 'error')
        return nil
    end
    return place
end

RegisterCommand('gesundheit', function(src) showMenu(src) end, false)

RegisterCommand('arzttermin', function(src, args)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    local key = args[1] and args[1]:lower() or nil
    if not key then
        local rows = MySQL.query.await(
            'SELECT * FROM rp_health_services WHERE active = 1 ORDER BY sort_order') or {}
        TriggerClientEvent('gesundheit_plus:services', src, rows)
        return
    end
    local service = MySQL.single.await(
        'SELECT * FROM rp_health_services WHERE service_key = ? AND active = 1', { key })
    if not service then notify(src, 'Unbekannte Leistung. Liste: /arzttermin', 'error') return end
    local maxOpen = math.max(1, math.floor(setting('health_max_open_appointments', 3)))
    local open = MySQL.single.await([[
        SELECT COUNT(*) AS n FROM rp_health_appointments
        WHERE citizenid = ? AND status = 'gebucht']], { c })
    if open and tonumber(open.n) >= maxOpen then
        notify(src, ('Maximal %d offene Termine. Liste: /meinetermine'):format(maxOpen), 'error')
        return
    end
    local waitHours = math.max(1, math.floor(tonumber(service.wait_hours) or 24))
    local fee = math.max(0, math.floor(tonumber(service.fee) or 0))
    if not payFee(src, c, fee, 'Gesundheit Termin ' .. service.label) then return end
    local id = MySQL.insert.await([[
        INSERT INTO rp_health_appointments
            (citizenid, service_key, status, fee_paid, appointment_at)
        VALUES (?, ?, 'gebucht', ?, DATE_ADD(NOW(), INTERVAL ? HOUR))]],
        { c, key, fee, waitHours })
    if not id then
        refund(c, fee, 'Gesundheit Termin Rueckbuchung')
        notify(src, 'Terminbuchung fehlgeschlagen, Gebuehr zurueckgebucht.', 'error') return
    end
    addRecord(c, 'termin', service.label .. ' gebucht', service.place_label)
    giveItem(src, 'termin_karte')
    notify(src, ('Termin gebucht: %s in %d Stunden (%s). Liste: /meinetermine')
        :format(service.label, waitHours, service.place_label), 'success')
end, false)

RegisterCommand('meinetermine', function(src)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    TriggerClientEvent('gesundheit_plus:appointments', src, myAppointments(c))
end, false)

RegisterCommand('terminabsagen', function(src, args)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    local id = tonumber(args[1])
    if not id then notify(src, 'Nutzung: /terminabsagen ID (Liste: /meinetermine)', 'error') return end
    local changed = MySQL.update.await([[
        UPDATE rp_health_appointments SET status = 'abgesagt', updated_at = NOW()
        WHERE id = ? AND citizenid = ? AND status = 'gebucht']], { id, c })
    notify(src, changed and changed > 0 and 'Termin abgesagt, Gebuehr wird nicht erstattet.'
        or 'Kein offener Termin mit dieser ID gefunden.',
        changed and changed > 0 and 'success' or 'error')
end, false)

RegisterCommand('untersuchung', function(src)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    local place = requireClinic(src)
    if not place then return end
    local cooldownDays = math.max(0, math.floor(setting('health_exam_cooldown_days', 7)))
    if cooldownDays > 0 then
        local last = MySQL.single.await([[
            SELECT TIMESTAMPDIFF(DAY, MAX(created_at), NOW()) AS days
            FROM rp_health_records WHERE citizenid = ? AND record_type = 'untersuchung']], { c })
        if last and last.days and tonumber(last.days) < cooldownDays then
            notify(src, ('Naechste Vorsorge in %d Tagen.'):format(cooldownDays - tonumber(last.days)), 'error')
            return
        end
    end
    local fee = math.max(0, math.floor(setting('health_exam_fee', 60)))
    if not payFee(src, c, fee, 'Gesundheit Untersuchung') then return end
    local results = { 'alles in Ordnung', 'Blutdruck ok, mehr Bewegung empfohlen',
        'Laborwerte gut', 'Ruecken schonen, Sport empfohlen' }
    local result = results[math.random(1, #results)]
    addRecord(c, 'untersuchung', result, place.label)
    giveItem(src, 'gesundheitskarte')
    notify(src, ('Untersuchung fertig (%s): %s. Akte: /gesundheitsakte'):format(place.label, result), 'success')
end, false)

RegisterCommand('impfung', function(src, args)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    local place = requireClinic(src)
    if not place then return end
    local kinds = {
        grippe = 'Grippe', tetanus = 'Tetanus', corona = 'Corona-Auffrischung',
        zecken = 'FSME/Zecken',
    }
    local key = args[1] and args[1]:lower() or nil
    if not key or not kinds[key] then
        notify(src, 'Nutzung: /impfung grippe|tetanus|corona|zecken', 'error') return
    end
    local cooldownDays = math.max(0, math.floor(setting('health_vaccine_cooldown_days', 30)))
    if cooldownDays > 0 then
        local last = MySQL.single.await([[
            SELECT TIMESTAMPDIFF(DAY, MAX(created_at), NOW()) AS days
            FROM rp_health_records
            WHERE citizenid = ? AND record_type = 'impfung' AND detail = ?]],
            { c, kinds[key] })
        if last and last.days and tonumber(last.days) < cooldownDays then
            notify(src, ('Diese Impfung erst wieder in %d Tagen.'):format(cooldownDays - tonumber(last.days)), 'error')
            return
        end
    end
    local fee = math.max(0, math.floor(setting('health_vaccine_fee', 25)))
    if not payFee(src, c, fee, 'Gesundheit Impfung ' .. kinds[key]) then return end
    addRecord(c, 'impfung', kinds[key], place.label)
    giveItem(src, 'impfpass')
    notify(src, ('Geimpft: %s (%s). Impfpass: /impfpass'):format(kinds[key], place.label), 'success')
end, false)

RegisterCommand('impfpass', function(src)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    TriggerClientEvent('gesundheit_plus:record', src,
        { name = charName(c), records = myRecords(c, 'impfung') })
end, false)

RegisterCommand('blutspende', function(src)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    local place = requireClinic(src)
    if not place then return end
    local cooldownDays = math.max(1, math.floor(setting('health_blood_cooldown_days', 14)))
    local last = MySQL.single.await([[
        SELECT TIMESTAMPDIFF(DAY, MAX(created_at), NOW()) AS days
        FROM rp_health_records WHERE citizenid = ? AND record_type = 'blutspende']], { c })
    if last and last.days and tonumber(last.days) < cooldownDays then
        notify(src, ('Naechste Blutspende in %d Tagen.'):format(cooldownDays - tonumber(last.days)), 'error')
        return
    end
    local reward = math.max(0, math.floor(setting('health_blood_reward', 40)))
    addRecord(c, 'blutspende', 'Blutspende, Aufwandsentschaedigung ' .. reward .. ' Euro Spielgeld', place.label)
    giveItem(src, 'blutspende_ausweis')
    if reward > 0 then
        pcall(function() return exports.core:AddMoney(c, 'bank', reward, 'Gesundheit Blutspende') end)
    end
    notify(src, ('Danke fuer deine Blutspende (%s). %d Euro Spielgeld aufs Konto.')
        :format(place.label, reward), 'success')
end, false)

RegisterCommand('rezept', function(src)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    local place = requireClinic(src)
    if not place then return end
    local recentDays = math.max(1, math.floor(setting('health_prescription_exam_days', 14)))
    local exam = MySQL.single.await([[
        SELECT id FROM rp_health_records
        WHERE citizenid = ? AND record_type = 'untersuchung'
          AND created_at >= DATE_SUB(NOW(), INTERVAL ? DAY)
        ORDER BY created_at DESC LIMIT 1]], { c, recentDays })
    if not exam then
        notify(src, ('Rezept nur nach Untersuchung (letzte %d Tage). Erst /untersuchung.'):format(recentDays), 'error')
        return
    end
    local validDays = math.max(1, math.floor(setting('health_prescription_valid_days', 7)))
    local number = ('REZ-%06d'):format(math.random(100000, 999999))
    MySQL.insert.await([[
        INSERT INTO rp_health_prescriptions
            (citizenid, prescription_number, status, valid_until)
        VALUES (?, ?, 'gueltig', DATE_ADD(NOW(), INTERVAL ? DAY))]],
        { c, number, validDays })
    addRecord(c, 'rezept', 'Rezept ' .. number .. ', gueltig ' .. validDays .. ' Tage', place.label)
    giveItem(src, 'rezept')
    notify(src, ('Rezept ausgestellt: %s, gueltig %d Tage. Apotheke: /apotheke'):format(number, validDays), 'success')
end, false)

RegisterCommand('apotheke', function(src)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    local place = nearestPlace(src, 'apotheke')
    if not place then
        notify(src, 'Das geht nur an der Apotheke Eisenach oder Gotha.', 'error') return
    end
    local price = math.max(0, math.floor(setting('health_medicine_price', 35)))
    notify(src, ('%s: Medikament %d Euro Spielgeld, nur mit gueltigem Rezept. Kaufen: /medikament')
        :format(place.label, price))
end, false)

RegisterCommand('medikament', function(src)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    local place = nearestPlace(src, 'apotheke')
    if not place then
        notify(src, 'Das geht nur an der Apotheke Eisenach oder Gotha.', 'error') return
    end
    local prescription = MySQL.single.await([[
        SELECT id, prescription_number FROM rp_health_prescriptions
        WHERE citizenid = ? AND status = 'gueltig' AND valid_until >= NOW()
        ORDER BY valid_until ASC LIMIT 1]], { c })
    if not prescription then
        notify(src, 'Kein gueltiges Rezept. Rezept am Klinikum mit /rezept nach Untersuchung.', 'error')
        return
    end
    local price = math.max(0, math.floor(setting('health_medicine_price', 35)))
    if not payFee(src, c, price, 'Gesundheit Medikament') then return end
    local changed = MySQL.update.await([[
        UPDATE rp_health_prescriptions SET status = 'eingeloest', redeemed_at = NOW()
        WHERE id = ? AND citizenid = ? AND status = 'gueltig']],
        { prescription.id, c })
    if not changed or changed <= 0 then
        refund(c, price, 'Gesundheit Medikament Rueckbuchung')
        notify(src, 'Rezept nicht mehr gueltig, Preis zurueckgebucht.', 'error') return
    end
    addRecord(c, 'medikament', 'Medikament auf Rezept ' .. prescription.prescription_number, place.label)
    giveItem(src, 'medikament')
    notify(src, ('Medikament erhalten (%s), Rezept %s eingeloest.')
        :format(place.label, prescription.prescription_number), 'success')
end, false)

RegisterCommand('krankmeldung', function(src, args)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    local place = requireClinic(src)
    if not place then return end
    local maxDays = math.max(1, math.floor(setting('health_sick_note_max_days', 5)))
    local days = math.min(maxDays, math.max(1, math.floor(tonumber(args[1]) or 2)))
    local fee = math.max(0, math.floor(setting('health_sick_note_fee', 20)))
    if not payFee(src, c, fee, 'Gesundheit Krankmeldung') then return end
    addRecord(c, 'krankmeldung', ('Krankmeldung %d Tage fuer den Job'):format(days), place.label)
    giveItem(src, 'krankmeldung')
    notify(src, ('Krankmeldung ausgestellt: %d Tage (%s).'):format(days, place.label), 'success')
end, false)

RegisterCommand('gesundheitsakte', function(src, args)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    local target = tonumber(args[1])
    if not target or target <= 0 then
        TriggerClientEvent('gesundheit_plus:record', src,
            { name = charName(c), records = myRecords(c) })
        return
    end
    local tc = cid(target)
    if not tc then notify(src, 'Spieler nicht online oder Charakter nicht geladen.', 'error') return end
    if tc ~= c and not nearPlayer(src, target, setting('health_show_distance', 10)) then
        notify(src, 'Dafuer musst du in der Naehe des Spielers sein.', 'error') return
    end
    TriggerClientEvent('gesundheit_plus:record', target,
        { name = charName(c), records = myRecords(c) })
    notify(src, ('Gesundheitsakte %s gezeigt.'):format(tc == c and 'dir selbst' or charName(tc)), 'success')
end, false)
