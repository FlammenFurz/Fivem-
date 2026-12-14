-- Eisenach RP v24 Gesundheit Plus (Korrektur): KEINE automatische
-- Behandlung und kein NPC-Arzt. Patienten stellen Anfrage/Termin,
-- Rettungsdienst-Spieler (Job ambulance) im Dienst nehmen an und
-- behandeln/untersuchen/impfen/nehmen Blutspende ab/stellen Rezept
-- und Krankmeldung aus. Bezahlung nur Spielgeld an Fraktion +
-- behandelnder Spieler, Warteschlange, Leitstelle/Divera, alles SQL.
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
local function jobOf(src)
    local c = cid(src)
    local ch = c and MySQL.single.await(
        'SELECT job, job_grade FROM rp_characters WHERE citizenid = ?', { c })
    return ch and ch.job or 'arbeitslos', ch and tonumber(ch.job_grade) or 0
end
local function isMedicOnDuty(src)
    local c = cid(src)
    if not c or jobOf(src) ~= 'ambulance' then return false end
    local pj = MySQL.single.await(
        'SELECT on_duty FROM rp_player_jobs WHERE citizenid = ? AND job = ?', { c, 'ambulance' })
    return pj ~= nil and tonumber(pj.on_duty) == 1
end
local function srcOf(c)
    for _, s in ipairs(GetPlayers()) do
        local src = tonumber(s)
        if src and cid(src) == c then return src end
    end
    return nil
end
local function medicsOnDuty()
    local out = {}
    for _, s in ipairs(GetPlayers()) do
        local src = tonumber(s)
        if src and isMedicOnDuty(src) then out[#out + 1] = src end
    end
    return out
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
local function giveItem(src, item)
    if not src or not item or item == '' then return true end
    local ok, result = pcall(function() return exports.ox_inventory:AddItem(src, item, 1) end)
    return ok and result ~= false
end
local function addRecord(c, recordType, detail, placeLabel)
    return MySQL.insert.await([[
        INSERT INTO rp_health_records (citizenid, record_type, detail, place_label)
        VALUES (?, ?, ?, ?)]], { c, recordType, detail, placeLabel or '' })
end
local TYPE_LABEL = {
    termin = 'Arzttermin', untersuchung = 'Untersuchung', impfung = 'Impfung',
    blutspende = 'Blutspende', rezept = 'Rezept', krankmeldung = 'Krankmeldung',
    behandlung = 'Behandlung',
}
local STATUS_LABEL = {
    wartet = 'wartet auf Rettungsdienst', angenommen = 'vom Rettungsdienst angenommen',
    erledigt = 'erledigt', abgesagt = 'abgesagt', abgelehnt = 'abgelehnt',
    gebucht = 'wartet auf Rettungsdienst',
}
local function feeFor(requestType, serviceKey)
    if serviceKey and serviceKey ~= '' then
        local s = MySQL.single.await(
            'SELECT fee FROM rp_health_services WHERE service_key = ? AND active = 1', { serviceKey })
        if s then return math.max(0, math.floor(tonumber(s.fee) or 0)) end
    end
    local fees = {
        untersuchung = setting('health_exam_fee', 60),
        impfung = setting('health_vaccine_fee', 25),
        krankmeldung = setting('health_sick_note_fee', 20),
        behandlung = setting('health_treatment_fee', 50),
        blutspende = 0, rezept = 0, termin = 0,
    }
    return math.max(0, math.floor(tonumber(fees[requestType]) or 0))
end
local function alertMedics(requestId, patientName, label, note, pos)
    -- Leitstelle + Divera-Melder Rettungsdienst (keine E57-Sirene).
    local callId = MySQL.insert.await([[
        INSERT INTO rp_dispatch_calls (agency, caller_citizenid, description, priority, x, y, z, status)
        VALUES ('ambulance', ?, ?, 2, ?, ?, ?, 'offen')]],
        { '', ('Gesundheit-Anfrage #%d: %s fuer %s. %s'):format(requestId, label, patientName, note or ''),
          pos.x, pos.y, pos.z })
    MySQL.update.await('UPDATE rp_health_appointments SET dispatch_call_id = ? WHERE id = ?',
        { callId, requestId })
    TriggerEvent('feuerwehr:dispatchAlarm', {
        callId = callId, agency = 'ambulance', cityKey = 'eisenach',
        description = ('Gesundheit-Anfrage #%d: %s fuer %s. Annehmen: /rettungsqueue')
            :format(requestId, label, patientName),
        x = pos.x, y = pos.y, z = pos.z, source = 'gesundheit',
    })
    for _, medicSrc in ipairs(medicsOnDuty()) do
        notify(medicSrc, ('Neue Gesundheit-Anfrage #%d: %s fuer %s. Warteschlange: /rettungsqueue')
            :format(requestId, label, patientName), 'inform')
    end
    return callId
end
local function createRequest(src, requestType, serviceKey, note)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return nil end
    local maxOpen = math.max(1, math.floor(setting('health_max_open_appointments', 3)))
    local open = MySQL.single.await([[
        SELECT COUNT(*) AS n FROM rp_health_appointments
        WHERE citizenid = ? AND status IN ('wartet','angenommen','gebucht')]], { c })
    if open and tonumber(open.n) >= maxOpen then
        notify(src, ('Maximal %d offene Anfragen. Liste: /meinetermine'):format(maxOpen), 'error')
        return nil
    end
    local label = TYPE_LABEL[requestType] or requestType
    if serviceKey and serviceKey ~= '' then
        local s = MySQL.single.await(
            'SELECT label FROM rp_health_services WHERE service_key = ? AND active = 1', { serviceKey })
        if s then label = s.label end
    end
    local ped = GetPlayerPed(src)
    local pos = ped and ped ~= 0 and GetEntityCoords(ped) or vector3(0.0, 0.0, 0.0)
    local id = MySQL.insert.await([[
        INSERT INTO rp_health_appointments
            (citizenid, service_key, request_type, note, status, fee_paid, appointment_at)
        VALUES (?, ?, ?, ?, 'wartet', 0, NOW())]],
        { c, serviceKey or requestType, requestType, (note or ''):sub(1, 200) })
    if not id then notify(src, 'Anfrage fehlgeschlagen.', 'error') return nil end
    alertMedics(id, charName(c), label, note, pos)
    local waiting = MySQL.single.await([[
        SELECT COUNT(*) AS n FROM rp_health_appointments
        WHERE status = 'wartet' AND id <= ?]], { id })
    local medics = #medicsOnDuty()
    if medics == 0 then
        notify(src, ('Anfrage #%d in Warteschlange (Position %d). Aktuell kein Rettungsdienst im Dienst - keine automatische Behandlung. Notfall: 112 per Handy/Leitstelle.')
            :format(id, waiting and tonumber(waiting.n) or 1), 'error')
    else
        notify(src, ('Anfrage #%d gesendet: %s. Warteschlange Position %d, %d Rettungsdienst im Dienst. Bezahlung erst bei Behandlung, nur Spielgeld.')
            :format(id, label, waiting and tonumber(waiting.n) or 1, medics), 'success')
    end
    giveItem(src, 'termin_karte')
    return id
end
local function myRequests(c)
    local rows = MySQL.query.await([[
        SELECT a.*, COALESCE(s.label, a.request_type) AS label,
               COALESCE(s.place_label, 'Klinikum Eisenach / Gotha') AS place_label
        FROM rp_health_appointments a
        LEFT JOIN rp_health_services s ON s.service_key = a.service_key
        WHERE a.citizenid = ? AND a.status IN ('wartet','angenommen','gebucht')
        ORDER BY a.id ASC LIMIT 30]], { c }) or {}
    for _, r in ipairs(rows) do
        r.status_label = STATUS_LABEL[r.status] or r.status
        r.type_label = TYPE_LABEL[r.request_type] or r.label
        if r.medic_citizenid and r.medic_citizenid ~= '' then
            r.medic_name = charName(r.medic_citizenid)
        end
    end
    return rows
end
local function queueRows(medicCid)
    local rows = MySQL.query.await([[
        SELECT a.*, COALESCE(s.label, a.request_type) AS label
        FROM rp_health_appointments a
        LEFT JOIN rp_health_services s ON s.service_key = a.service_key
        WHERE a.status = 'wartet'
           OR (a.status = 'angenommen' AND a.medic_citizenid = ?)
        ORDER BY a.id ASC LIMIT 30]], { medicCid }) or {}
    for _, r in ipairs(rows) do
        r.status_label = STATUS_LABEL[r.status] or r.status
        r.type_label = TYPE_LABEL[r.request_type] or r.label
        r.patient_name = charName(r.citizenid)
    end
    return rows
end
local function requireMedic(src)
    if not isMedicOnDuty(src) then
        notify(src, 'Nur Rettungsdienst-Spieler im Dienst. Dienst beginnen: /dienst', 'error')
        return false
    end
    return true
end
local function acceptedRequest(medicCid, requestId, requestType)
    local row
    if requestId then
        row = MySQL.single.await(
            'SELECT * FROM rp_health_appointments WHERE id = ?', { requestId })
    else
        row = MySQL.single.await([[
            SELECT * FROM rp_health_appointments
            WHERE medic_citizenid = ? AND status = 'angenommen' AND request_type = ?
            ORDER BY id ASC LIMIT 1]], { medicCid, requestType })
    end
    if not row then return nil, 'Keine angenommene Anfrage gefunden. Warteschlange: /rettungsqueue' end
    if row.status ~= 'angenommen' or row.medic_citizenid ~= medicCid then
        return nil, 'Anfrage erst annehmen: /patientannehmen ' .. tostring(row.id)
    end
    if requestType and row.request_type ~= requestType and row.request_type ~= 'termin' then
        return nil, ('Anfrage #%d ist %s, nicht %s.'):format(
            row.id, TYPE_LABEL[row.request_type] or row.request_type, TYPE_LABEL[requestType] or requestType)
    end
    return row
end
local function payTreatment(patientCid, medicCid, fee, reason)
    fee = math.max(0, math.floor(tonumber(fee) or 0))
    if fee <= 0 then return true, 0, 0 end
    local ok, removed = pcall(function()
        return exports.core:RemoveMoney(patientCid, 'cash', fee, reason)
    end)
    if not ok or not removed then return false, 0, 0 end
    local share = math.min(100, math.max(0, math.floor(setting('health_medic_share_percent', 30))))
    local medicAmount = math.floor(fee * share / 100)
    local factionAmount = fee - medicAmount
    if medicAmount > 0 then
        pcall(function() return exports.core:AddMoney(medicCid, 'bank', medicAmount, reason .. ' Anteil') end)
    end
    MySQL.insert.await([[
        INSERT INTO rp_health_faction_balance (faction_key, balance) VALUES ('ambulance', ?)
        ON DUPLICATE KEY UPDATE balance = balance + VALUES(balance)]], { factionAmount })
    return true, medicAmount, factionAmount
end
local function completeRequest(src, row, detail, item)
    local medicCid = cid(src)
    local patientSrc = srcOf(row.citizenid)
    if not patientSrc then
        notify(src, 'Patient ist nicht online. Behandlung nur mit Spieler vor Ort.', 'error')
        return false
    end
    if not nearPlayer(src, patientSrc, setting('health_treat_distance', 10)) then
        notify(src, 'Patient muss in deiner Naehe sein (Klinikum/Einsatzort).', 'error')
        return false
    end
    local fee = feeFor(row.request_type, row.service_key)
    local paid, medicAmount, factionAmount = payTreatment(
        row.citizenid, medicCid, fee, 'Gesundheit ' .. (TYPE_LABEL[row.request_type] or row.request_type))
    if not paid then
        notify(src, ('Patient hat nicht genug Bargeld. Gebuehr: %d Euro Spielgeld.'):format(fee), 'error')
        notify(patientSrc, ('Behandlung abgebrochen: Gebuehr %d Euro Spielgeld fehlt.'):format(fee), 'error')
        return false
    end
    local changed = MySQL.update.await([[
        UPDATE rp_health_appointments
        SET status = 'erledigt', fee_paid = ?, completed_at = NOW(), updated_at = NOW()
        WHERE id = ? AND status = 'angenommen' AND medic_citizenid = ?]],
        { fee, row.id, medicCid })
    if not changed or changed <= 0 then
        notify(src, 'Anfrage ist nicht mehr offen.', 'error') return false
    end
    if row.dispatch_call_id then
        MySQL.update.await(
            "UPDATE rp_dispatch_calls SET status = 'erledigt' WHERE id = ?", { row.dispatch_call_id })
    end
    MySQL.insert.await([[
        INSERT INTO rp_health_payments
            (appointment_id, patient_citizenid, medic_citizenid, amount, medic_amount, faction_amount)
        VALUES (?, ?, ?, ?, ?, ?)]],
        { row.id, row.citizenid, medicCid, fee, medicAmount, factionAmount })
    local place = nearestPlace(src)
    addRecord(row.citizenid, row.request_type,
        detail .. ' | Rettungsdienst: ' .. charName(medicCid),
        place and place.label or 'Klinikum Eisenach / Gotha')
    if item then giveItem(patientSrc, item) end
    TriggerClientEvent('rettungsdienst:heal', patientSrc)
    notify(patientSrc, ('Behandlung durch Rettungsdienst %s fertig: %s. Bezahlt: %d Euro Spielgeld.')
        :format(charName(medicCid), detail, fee), 'success')
    notify(src, ('Patient %s behandelt: %s. Du erhaeltst %d Euro, Fraktion %d Euro Spielgeld.')
        :format(charName(row.citizenid), detail, medicAmount, factionAmount), 'success')
    return true
end
local function showMenu(src)
    local place = nearestPlace(src)
    local queue = MySQL.single.await(
        "SELECT COUNT(*) AS n FROM rp_health_appointments WHERE status = 'wartet'")
    TriggerClientEvent('gesundheit_plus:menu', src, {
        place = place and place.label or 'Klinikum Eisenach / Gotha',
        near = place ~= nil,
        medic = isMedicOnDuty(src),
        medics = #medicsOnDuty(),
        queue = queue and tonumber(queue.n) or 0,
    })
end

RegisterCommand('gesundheit', function(src) showMenu(src) end, false)

RegisterCommand('arzttermin', function(src, args)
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
    createRequest(src, 'termin', key, table.concat(args, ' ', 2))
end, false)

RegisterCommand('meinetermine', function(src)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    TriggerClientEvent('gesundheit_plus:appointments', src, myRequests(c))
end, false)

RegisterCommand('terminabsagen', function(src, args)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    local id = tonumber(args[1])
    if not id then notify(src, 'Nutzung: /terminabsagen ID (Liste: /meinetermine)', 'error') return end
    local changed = MySQL.update.await([[
        UPDATE rp_health_appointments SET status = 'abgesagt', updated_at = NOW()
        WHERE id = ? AND citizenid = ? AND status IN ('wartet','angenommen','gebucht')]], { id, c })
    notify(src, changed and changed > 0 and 'Anfrage abgesagt. Es wurde nichts abgebucht.'
        or 'Keine offene Anfrage mit dieser ID gefunden.',
        changed and changed > 0 and 'success' or 'error')
end, false)

-- Patienten-Anfragen (keine automatische Behandlung)
RegisterCommand('untersuchung', function(src, args)
    if isMedicOnDuty(src) and tonumber(args[1]) then
        local row, err = acceptedRequest(cid(src), tonumber(args[1]), 'untersuchung')
        if not row then notify(src, err, 'error') return end
        local results = { 'alles in Ordnung', 'Blutdruck ok, mehr Bewegung empfohlen',
            'Laborwerte gut', 'Ruecken schonen, Sport empfohlen' }
        completeRequest(src, row, 'Untersuchung: ' .. results[math.random(1, #results)], 'gesundheitskarte')
        return
    end
    createRequest(src, 'untersuchung', nil, table.concat(args or {}, ' '))
end, false)

RegisterCommand('impfung', function(src, args)
    local kinds = { grippe = 'Grippe', tetanus = 'Tetanus',
        corona = 'Corona-Auffrischung', zecken = 'FSME/Zecken' }
    if isMedicOnDuty(src) and tonumber(args[1]) then
        local kind = args[2] and args[2]:lower() or nil
        if not kind or not kinds[kind] then
            notify(src, 'Nutzung Rettungsdienst: /impfung ANFRAGE_ID grippe|tetanus|corona|zecken', 'error')
            return
        end
        local row, err = acceptedRequest(cid(src), tonumber(args[1]), 'impfung')
        if not row then notify(src, err, 'error') return end
        completeRequest(src, row, 'Impfung: ' .. kinds[kind], 'impfpass')
        return
    end
    local kind = args[1] and args[1]:lower() or nil
    if not kind or not kinds[kind] then
        notify(src, 'Nutzung Patient: /impfung grippe|tetanus|corona|zecken (Anfrage an Rettungsdienst)', 'error')
        return
    end
    createRequest(src, 'impfung', nil, kinds[kind])
end, false)

RegisterCommand('blutspende', function(src, args)
    if isMedicOnDuty(src) and tonumber(args[1]) then
        local row, err = acceptedRequest(cid(src), tonumber(args[1]), 'blutspende')
        if not row then notify(src, err, 'error') return end
        if completeRequest(src, row, 'Blutspende abgenommen', 'blutspende_ausweis') then
            local reward = math.max(0, math.floor(setting('health_blood_reward', 40)))
            if reward > 0 then
                pcall(function()
                    return exports.core:AddMoney(row.citizenid, 'bank', reward, 'Gesundheit Blutspende')
                end)
                local patientSrc = srcOf(row.citizenid)
                if patientSrc then
                    notify(patientSrc, ('Blutspende: %d Euro Spielgeld aufs Konto.'):format(reward), 'success')
                end
            end
        end
        return
    end
    createRequest(src, 'blutspende', nil, table.concat(args or {}, ' '))
end, false)

RegisterCommand('rezept', function(src, args)
    if isMedicOnDuty(src) and tonumber(args[1]) then
        local row, err = acceptedRequest(cid(src), tonumber(args[1]), 'rezept')
        if not row then notify(src, err, 'error') return end
        local recentDays = math.max(1, math.floor(setting('health_prescription_exam_days', 14)))
        local exam = MySQL.single.await([[
            SELECT id FROM rp_health_records
            WHERE citizenid = ? AND record_type = 'untersuchung'
              AND created_at >= DATE_SUB(NOW(), INTERVAL ? DAY)
            ORDER BY created_at DESC LIMIT 1]], { row.citizenid, recentDays })
        if not exam then
            notify(src, ('Rezept nur nach Untersuchung durch Rettungsdienst (letzte %d Tage).'):format(recentDays), 'error')
            return
        end
        local validDays = math.max(1, math.floor(setting('health_prescription_valid_days', 7)))
        local number = ('REZ-%06d'):format(math.random(100000, 999999))
        if completeRequest(src, row,
            ('Rezept %s ausgestellt, gueltig %d Tage'):format(number, validDays), 'rezept') then
            MySQL.insert.await([[
                INSERT INTO rp_health_prescriptions
                    (citizenid, prescription_number, status, valid_until)
                VALUES (?, ?, 'gueltig', DATE_ADD(NOW(), INTERVAL ? DAY))]],
                { row.citizenid, number, validDays })
        end
        return
    end
    createRequest(src, 'rezept', nil, table.concat(args or {}, ' '))
end, false)

RegisterCommand('krankmeldung', function(src, args)
    if isMedicOnDuty(src) and tonumber(args[1]) then
        local maxDays = math.max(1, math.floor(setting('health_sick_note_max_days', 5)))
        local days = math.min(maxDays, math.max(1, math.floor(tonumber(args[2]) or 2)))
        local row, err = acceptedRequest(cid(src), tonumber(args[1]), 'krankmeldung')
        if not row then notify(src, err, 'error') return end
        completeRequest(src, row, ('Krankmeldung %d Tage ausgestellt'):format(days), 'krankmeldung')
        return
    end
    createRequest(src, 'krankmeldung', nil, table.concat(args or {}, ' '))
end, false)

-- Rettungsdienst-Menue / Warteschlange
RegisterCommand('rettungsqueue', function(src)
    if not requireMedic(src) then return end
    TriggerClientEvent('gesundheit_plus:queue', src, queueRows(cid(src)))
end, false)

RegisterCommand('patientannehmen', function(src, args)
    if not requireMedic(src) then return end
    local id = tonumber(args[1])
    if not id then notify(src, 'Nutzung: /patientannehmen ID (Liste: /rettungsqueue)', 'error') return end
    local changed = MySQL.update.await([[
        UPDATE rp_health_appointments
        SET status = 'angenommen', medic_citizenid = ?, accepted_at = NOW(), updated_at = NOW()
        WHERE id = ? AND status = 'wartet']], { cid(src), id })
    if not changed or changed <= 0 then
        notify(src, 'Anfrage nicht mehr in Warteschlange.', 'error') return
    end
    local row = MySQL.single.await('SELECT * FROM rp_health_appointments WHERE id = ?', { id })
    local patientSrc = row and srcOf(row.citizenid)
    if patientSrc then
        notify(patientSrc, ('Rettungsdienst %s hat deine Anfrage #%d angenommen. Bitte am Klinikum/Einsatzort warten.')
            :format(charName(cid(src)), id), 'success')
    end
    notify(src, ('Anfrage #%d angenommen: %s. Behandeln: /behandeln %d')
        :format(id, row and charName(row.citizenid) or '?', id), 'success')
end, false)

RegisterCommand('patientablehnen', function(src, args)
    if not requireMedic(src) then return end
    local id = tonumber(args[1])
    if not id then notify(src, 'Nutzung: /patientablehnen ID', 'error') return end
    local row = MySQL.single.await('SELECT * FROM rp_health_appointments WHERE id = ?', { id })
    local changed = MySQL.update.await([[
        UPDATE rp_health_appointments
        SET status = 'wartet', medic_citizenid = NULL, accepted_at = NULL, updated_at = NOW()
        WHERE id = ? AND status = 'angenommen' AND medic_citizenid = ?]], { id, cid(src) })
    if (not changed or changed <= 0) and row and row.status == 'wartet' then
        notify(src, 'Anfrage bleibt in Warteschlange fuer anderen Rettungsdienst.', 'inform')
        return
    end
    notify(src, changed and changed > 0 and 'Anfrage zurueck in Warteschlange gelegt.'
        or 'Keine angenommene Anfrage mit dieser ID.',
        changed and changed > 0 and 'success' or 'error')
end, false)

RegisterCommand('behandeln', function(src, args)
    if not requireMedic(src) then return end
    local id = tonumber(args[1])
    if not id then notify(src, 'Nutzung: /behandeln ANFRAGE_ID [TEXT]', 'error') return end
    local row, err = acceptedRequest(cid(src), id, nil)
    if not row then notify(src, err, 'error') return end
    local detail = table.concat(args, ' ', 2)
    if detail == '' then detail = (TYPE_LABEL[row.request_type] or 'Behandlung') .. ' durchgefuehrt' end
    local items = { untersuchung = 'gesundheitskarte', impfung = 'impfpass',
        blutspende = 'blutspende_ausweis', krankmeldung = 'krankmeldung' }
    completeRequest(src, row, detail, items[row.request_type])
end, false)

RegisterCommand('rettungsbilanz', function(src)
    if not requireMedic(src) then return end
    local c = cid(src)
    local faction = MySQL.single.await(
        "SELECT balance FROM rp_health_faction_balance WHERE faction_key = 'ambulance'")
    local own = MySQL.single.await([[
        SELECT COUNT(*) AS n, COALESCE(SUM(medic_amount),0) AS earned
        FROM rp_health_payments WHERE medic_citizenid = ?]], { c })
    local waiting = MySQL.single.await(
        "SELECT COUNT(*) AS n FROM rp_health_appointments WHERE status = 'wartet'")
    notify(src, ('Rettungsdienst-Bilanz: Fraktionskonto %d Euro, deine Behandlungen %d, dein Anteil %d Euro Spielgeld, Warteschlange %d.')
        :format(faction and math.floor(tonumber(faction.balance) or 0) or 0,
            own and tonumber(own.n) or 0, own and math.floor(tonumber(own.earned) or 0) or 0,
            waiting and tonumber(waiting.n) or 0), 'success')
end, false)

-- Akte / Impfpass / Apotheke (Medikament nur mit Rezept vom Rettungsdienst)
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
    for _, r in ipairs(rows) do r.record_label = TYPE_LABEL[r.record_type] or r.record_type end
    return rows
end

RegisterCommand('impfpass', function(src)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    TriggerClientEvent('gesundheit_plus:record', src,
        { name = charName(c), records = myRecords(c, 'impfung') })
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

RegisterCommand('apotheke', function(src)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    local place = nearestPlace(src, 'apotheke')
    if not place then
        notify(src, 'Das geht nur an der Apotheke Eisenach oder Gotha.', 'error') return
    end
    local price = math.max(0, math.floor(setting('health_medicine_price', 35)))
    notify(src, ('%s: Medikament %d Euro Spielgeld, nur mit Rezept vom Rettungsdienst. Kaufen: /medikament')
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
        notify(src, 'Kein gueltiges Rezept. Rezept stellt nur Rettungsdienst-Spieler aus: /rezept Anfrage stellen.', 'error')
        return
    end
    local price = math.max(0, math.floor(setting('health_medicine_price', 35)))
    local ok, removed = pcall(function()
        return exports.core:RemoveMoney(c, 'cash', price, 'Gesundheit Medikament')
    end)
    if not ok or not removed then
        notify(src, ('Nicht genug Bargeld. Preis: %d Euro Spielgeld.'):format(price), 'error') return
    end
    local changed = MySQL.update.await([[
        UPDATE rp_health_prescriptions SET status = 'eingeloest', redeemed_at = NOW()
        WHERE id = ? AND citizenid = ? AND status = 'gueltig']], { prescription.id, c })
    if not changed or changed <= 0 then
        pcall(function() return exports.core:AddMoney(c, 'cash', price, 'Gesundheit Medikament Rueckbuchung') end)
        notify(src, 'Rezept nicht mehr gueltig, Preis zurueckgebucht.', 'error') return
    end
    addRecord(c, 'behandlung', 'Medikament auf Rezept ' .. prescription.prescription_number, place.label)
    giveItem(src, 'medikament')
    notify(src, ('Medikament erhalten (%s), Rezept %s eingeloest.')
        :format(place.label, prescription.prescription_number), 'success')
end, false)
