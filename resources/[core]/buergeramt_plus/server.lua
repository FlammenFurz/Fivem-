-- Eisenach RP v21 Buergeramt Plus: Dokumente, Termine, Verlust,
-- Dokument zeigen/pruefen, Notfallkontakt. Alles SQL, serverseitig
-- geprueft, Gebuehren nur Spielgeld, 100% Selfmade.
local TITLE = 'Buergeramt Eisenach RP'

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
local function isAdmin(src)
    return src == 0 or IsPlayerAceAllowed(src, 'eisenach.admin')
end
local function charRow(c)
    if not c then return nil end
    return MySQL.single.await(
        'SELECT citizenid, firstname, lastname, birthdate, origin, job FROM rp_characters WHERE citizenid = ?', { c })
end
local function charName(c)
    local r = charRow(c)
    if r then return ((r.firstname or '?') .. ' ' .. (r.lastname or '')):gsub('%s+$', '') end
    return c or '?'
end
local function onlineCid(src)
    src = tonumber(src)
    if not src or src <= 0 then return nil, nil end
    return cid(src), src
end
local function near(src, target, maxDist)
    local a, b = GetPlayerPed(src), GetPlayerPed(target)
    if not a or a == 0 or not b or b == 0 then return false end
    return #(GetEntityCoords(a) - GetEntityCoords(b)) <= (maxDist or 10.0)
end
local function nearestOffice(src)
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then return nil end
    local pos = GetEntityCoords(ped)
    local rows = MySQL.query.await(
        'SELECT * FROM rp_civil_offices WHERE active = 1 ORDER BY sort_order') or {}
    local best, bestDist = nil, nil
    for _, r in ipairs(rows) do
        local dist = #(pos - vector3(tonumber(r.x) or 0.0, tonumber(r.y) or 0.0, tonumber(r.z) or 0.0))
        if not bestDist or dist < bestDist then best, bestDist = r, dist end
    end
    if best and bestDist <= (tonumber(best.radius) or setting('civil_office_distance', 25)) then
        return best, bestDist
    end
    return nil, bestDist
end
local function statusLabel(status)
    local labels = {
        beantragt = 'beantragt', bereit = 'bereit zur Abholung',
        gueltig = 'gueltig', verloren = 'als verloren gemeldet',
        abgelaufen = 'abgelaufen', ersetzt = 'ersetzt',
    }
    return labels[status] or status or '?'
end
local function refreshDocuments(c)
    MySQL.update.await([[
        UPDATE rp_civil_documents SET status = 'bereit'
        WHERE citizenid = ? AND status = 'beantragt' AND ready_at <= NOW()]], { c })
    MySQL.update.await([[
        UPDATE rp_civil_documents SET status = 'abgelaufen'
        WHERE citizenid = ? AND status = 'gueltig' AND valid_until IS NOT NULL AND valid_until < CURDATE()]], { c })
end
local function myDocuments(c)
    refreshDocuments(c)
    local rows = MySQL.query.await([[
        SELECT d.*, t.label FROM rp_civil_documents d
        JOIN rp_civil_document_types t ON t.document_key = d.document_key
        WHERE d.citizenid = ? ORDER BY d.created_at DESC LIMIT 30]], { c }) or {}
    for _, r in ipairs(rows) do r.status_label = statusLabel(r.status) end
    return rows
end
local function giveItem(src, item)
    if not item or item == '' then return true end
    local ok, result = pcall(function() return exports.ox_inventory:AddItem(src, item, 1) end)
    return ok and result ~= false
end

local function showMenu(src)
    local office = nearestOffice(src)
    TriggerClientEvent('buergeramt_plus:menu', src, {
        office = office and office.label or 'Rathaus Eisenach / Gotha',
        near = office ~= nil,
    })
end

RegisterCommand('buergeramt', function(src) showMenu(src) end, false)

RegisterCommand('dokumente', function(src)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    TriggerClientEvent('buergeramt_plus:documents', src, myDocuments(c))
end, false)

RegisterCommand('dokumentantrag', function(src, args)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    local key = args[1] and args[1]:lower() or nil
    if not key then
        local rows = MySQL.query.await(
            'SELECT * FROM rp_civil_document_types WHERE active = 1 ORDER BY sort_order') or {}
        TriggerClientEvent('buergeramt_plus:types', src, rows)
        return
    end
    local office = nearestOffice(src)
    if not office then
        notify(src, 'Antrag nur am Buergeramt Rathaus Eisenach oder Gotha.', 'error') return
    end
    local typ = MySQL.single.await(
        'SELECT * FROM rp_civil_document_types WHERE document_key = ? AND active = 1', { key })
    if not typ then notify(src, 'Unbekannte Dokumentart. Liste: /dokumentantrag', 'error') return end
    refreshDocuments(c)
    local open = MySQL.single.await([[
        SELECT id, status FROM rp_civil_documents
        WHERE citizenid = ? AND document_key = ? AND status IN ('beantragt','bereit','gueltig')
        ORDER BY id DESC LIMIT 1]], { c, key })
    if open then
        notify(src, ('%s hast du schon (%s). Liste: /dokumente'):format(typ.label, statusLabel(open.status)), 'error')
        return
    end
    local fee = math.max(0, math.floor(tonumber(typ.fee) or 0))
    if fee > 0 then
        local ok, removed = pcall(function()
            return exports.core:RemoveMoney(c, 'cash', fee, 'Buergeramt ' .. typ.label)
        end)
        if not ok or not removed then
            notify(src, ('Nicht genug Bargeld. Gebuehr: %d Euro Spielgeld.'):format(fee), 'error') return
        end
    end
    local number = ('EA-%s-%06d'):format(key:sub(1, 3):upper(), math.random(100000, 999999))
    local id = MySQL.insert.await([[
        INSERT INTO rp_civil_documents
            (citizenid, document_key, document_number, status, office_key, fee_paid, ready_at)
        VALUES (?, ?, ?, 'beantragt', ?, ?, DATE_ADD(NOW(), INTERVAL ? MINUTE))]],
        { c, key, number, office.office_key, fee, math.max(0, math.floor(tonumber(typ.processing_minutes) or 10)) })
    if not id then
        if fee > 0 then pcall(function() return exports.core:AddMoney(c, 'cash', fee, 'Buergeramt Rueckbuchung') end) end
        notify(src, 'Antrag fehlgeschlagen, Gebuehr zurueckgebucht.', 'error') return
    end
    notify(src, ('%s beantragt (%s). Bereit in %s Minuten, abholen mit /dokumentabholen.')
        :format(typ.label, number, typ.processing_minutes), 'success')
end, false)

RegisterCommand('dokumentabholen', function(src)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    local office = nearestOffice(src)
    if not office then notify(src, 'Abholung nur am Buergeramt Rathaus Eisenach oder Gotha.', 'error') return end
    refreshDocuments(c)
    local rows = MySQL.query.await([[
        SELECT d.id, d.document_key, d.document_number, t.label, t.item_key, t.validity_years
        FROM rp_civil_documents d
        JOIN rp_civil_document_types t ON t.document_key = d.document_key
        WHERE d.citizenid = ? AND d.status = 'bereit' ORDER BY d.ready_at]], { c }) or {}
    if #rows == 0 then
        notify(src, 'Kein Dokument bereit. Status: /dokumente', 'error') return
    end
    local done = 0
    for _, r in ipairs(rows) do
        if giveItem(src, r.item_key) then
            MySQL.update.await([[
                UPDATE rp_civil_documents
                SET status = 'gueltig', issued_at = NOW(),
                    valid_until = DATE_ADD(CURDATE(), INTERVAL ? YEAR)
                WHERE id = ? AND citizenid = ? AND status = 'bereit']],
                { math.max(1, math.floor(tonumber(r.validity_years) or 10)), r.id, c })
            done = done + 1
            notify(src, ('Abgeholt: %s (%s), gueltig %s Jahre.'):format(r.label, r.document_number, r.validity_years), 'success')
        else
            notify(src, ('Inventar voll, %s bleibt bereit.'):format(r.label), 'error')
        end
    end
    if done > 0 then TriggerClientEvent('buergeramt_plus:documents', src, myDocuments(c)) end
end, false)

RegisterCommand('dokumentverlust', function(src, args)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    local key = args[1] and args[1]:lower() or nil
    if not key then
        notify(src, 'Nutzung: /dokumentverlust ART (z. B. personalausweis). Liste: /dokumente', 'error')
        TriggerClientEvent('buergeramt_plus:documents', src, myDocuments(c))
        return
    end
    refreshDocuments(c)
    local changed = MySQL.update.await([[
        UPDATE rp_civil_documents SET status = 'verloren', lost_at = NOW()
        WHERE citizenid = ? AND document_key = ? AND status IN ('bereit','gueltig')]], { c, key })
    if not changed or changed == 0 then
        notify(src, 'Kein gueltiges Dokument dieser Art gefunden.', 'error') return
    end
    MySQL.insert.await([[
        INSERT INTO rp_dispatch_calls (agency, caller_citizenid, description, priority, status)
        VALUES ('police', ?, ?, 3, 'offen')]],
        { c, 'Verlustmeldung Buergeramt: ' .. key .. ' von ' .. charName(c) })
    notify(src, 'Verlust gemeldet und Dokument gesperrt. Neu beantragen: /dokumentantrag ' .. key, 'success')
end, false)

RegisterCommand('dokumentzeigen', function(src, args)
    local c = cid(src)
    local tc, target = onlineCid(args[1])
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    if not tc then notify(src, 'Nutzung: /dokumentzeigen SPIELER_ID', 'error') return end
    if tc ~= c and not near(src, target, setting('civil_show_distance', 10)) then
        notify(src, 'Dafuer musst du in der Naehe des Spielers sein.', 'error') return
    end
    refreshDocuments(c)
    local rows = MySQL.query.await([[
        SELECT d.document_number, d.status, d.valid_until, t.label
        FROM rp_civil_documents d
        JOIN rp_civil_document_types t ON t.document_key = d.document_key
        WHERE d.citizenid = ? AND d.status = 'gueltig' ORDER BY t.sort_order]], { c }) or {}
    for _, r in ipairs(rows) do r.status_label = statusLabel(r.status) end
    TriggerClientEvent('buergeramt_plus:shown', target, { name = charName(c), documents = rows })
    notify(src, ('Dokumente %s gezeigt.'):format(tc == c and 'dir selbst' or charName(tc)), 'success')
end, false)

RegisterCommand('dokumentpruefen', function(src, args)
    local c = cid(src)
    local tc, target = onlineCid(args[1])
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    if not tc then notify(src, 'Nutzung: /dokumentpruefen SPIELER_ID (nur Polizei/Gericht/Admin)', 'error') return end
    local me = charRow(c)
    local job = me and me.job or ''
    if not isAdmin(src) and job ~= 'police' and job ~= 'richter' then
        notify(src, 'Nur Polizei, Gericht oder Admin duerfen Dokumente pruefen.', 'error') return
    end
    if not near(src, target, setting('civil_show_distance', 10)) then
        notify(src, 'Dafuer musst du in der Naehe des Spielers sein.', 'error') return
    end
    refreshDocuments(tc)
    local rows = myDocuments(tc)
    TriggerClientEvent('buergeramt_plus:shown', src, { name = charName(tc), documents = rows })
    notify(target, 'Deine Dokumente wurden von ' .. charName(c) .. ' geprueft.')
end, false)

RegisterCommand('buergertermin', function(src, args)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    local action = args[1] and args[1]:lower() or nil
    if action == 'absagen' then
        local changed = MySQL.update.await([[
            UPDATE rp_civil_appointments SET status = 'abgesagt'
            WHERE citizenid = ? AND status = 'offen' AND appointment_at >= NOW()]], { c })
        notify(src, changed and changed > 0 and 'Termin abgesagt.' or 'Kein offener Termin.',
            changed and changed > 0 and 'success' or 'error')
        return
    end
    if action then
        local typ = MySQL.single.await(
            'SELECT document_key, label FROM rp_civil_document_types WHERE document_key = ? AND active = 1', { action })
        if not typ then notify(src, 'Unbekannte Art. Nutzung: /buergertermin [ART|absagen]', 'error') return end
        local office = nearestOffice(src)
        local officeKey = office and office.office_key or 'rathaus_eisenach'
        local slotMinutes = math.max(5, math.floor(setting('civil_appointment_slot_minutes', 30)))
        local id = MySQL.insert.await([[
            INSERT INTO rp_civil_appointments (citizenid, document_key, office_key, appointment_at, status)
            VALUES (?, ?, ?, DATE_ADD(NOW(), INTERVAL ? MINUTE), 'offen')]],
            { c, action, officeKey, slotMinutes })
        giveItem(src, 'terminzettel_buergeramt')
        notify(src, ('Termin gebucht: %s, naechster Slot in %d Minuten (Nr. %s). Absagen: /buergertermin absagen')
            :format(typ.label, slotMinutes, id or '-'), 'success')
        return
    end
    local rows = MySQL.query.await([[
        SELECT a.id, a.appointment_at, a.status, t.label
        FROM rp_civil_appointments a
        LEFT JOIN rp_civil_document_types t ON t.document_key = a.document_key
        WHERE a.citizenid = ? ORDER BY a.appointment_at DESC LIMIT 5]], { c }) or {}
    if #rows == 0 then
        notify(src, 'Kein Termin. Buchen: /buergertermin personalausweis')
        showMenu(src)
        return
    end
    for _, r in ipairs(rows) do
        notify(src, ('Termin Nr. %s: %s am %s (%s)'):format(r.id, r.label or 'Buergeramt', r.appointment_at, r.status))
    end
end, false)

RegisterCommand('notfallkontakt', function(src, args)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    if #args >= 2 then
        local phone = args[#args]
        local name = table.concat(args, ' ', 1, #args - 1)
        if #name > 80 then name = name:sub(1, 80) end
        if #phone > 24 then phone = phone:sub(1, 24) end
        MySQL.insert.await([[
            INSERT INTO rp_civil_emergency_contacts (citizenid, contact_name, contact_phone)
            VALUES (?, ?, ?)
            ON DUPLICATE KEY UPDATE contact_name = VALUES(contact_name),
                contact_phone = VALUES(contact_phone), updated_at = NOW()]], { c, name, phone })
        notify(src, ('Notfallkontakt gespeichert: %s, %s'):format(name, phone), 'success')
        return
    end
    local row = MySQL.single.await(
        'SELECT contact_name, contact_phone FROM rp_civil_emergency_contacts WHERE citizenid = ?', { c })
    if row then
        notify(src, ('Dein Notfallkontakt: %s, %s | Aendern: /notfallkontakt NAME TELEFON')
            :format(row.contact_name, row.contact_phone))
    else
        notify(src, 'Kein Notfallkontakt. Setzen: /notfallkontakt NAME TELEFON')
    end
end, false)
