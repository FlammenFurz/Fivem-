-- Eisenach RP v14 Polizei Plus: Leitstelle 110, MDT-Akten, Kontrolle,
-- Festnahme/Durchsuchung, Beweiskette/Asservaten, Stadt-Kameras,
-- Verfolgung, Streife, Panikknopf, Gerichts-Fall aus Festnahme.
-- Alles SQL, serverseitig geprueft, 100% Selfmade. Ergaenzt polizei/gericht,
-- ersetzt nichts (110/112, /einsatz, /mdt, /beweis, /haft bleiben).
local function cid(src)
    local ok, p = pcall(function() return exports.qbx_core:GetPlayer(src) end)
    if ok and p and p.PlayerData then return p.PlayerData.citizenid end
    return nil
end
local function jobOf(src)
    local ok, p = pcall(function() return exports.qbx_core:GetPlayer(src) end)
    if ok and p and p.PlayerData and p.PlayerData.job then return p.PlayerData.job.name end
    return 'arbeitslos'
end
local function notify(src, msg, typ)
    TriggerClientEvent('ox_lib:notify', src, { title = 'Polizei Eisenach', description = msg, type = typ or 'inform' })
end
local function setting(key, fallback)
    local ok, v = pcall(function() return exports.datenbank:GetSetting(key) end)
    local n = ok and tonumber(v) or nil
    return n or fallback
end
local function isPoliceDuty(src)
    local citizenid = cid(src)
    if not citizenid or jobOf(src) ~= 'police' then return false end
    local row = MySQL.single.await('SELECT on_duty FROM rp_player_jobs WHERE citizenid = ? AND job = ?', { citizenid, 'police' })
    return row and tonumber(row.on_duty) == 1
end
local function srcByCitizen(citizenid)
    for _, s in ipairs(GetPlayers()) do
        if cid(tonumber(s)) == citizenid then return tonumber(s) end
    end
    return nil
end
local function coords(src)
    local ped = GetPlayerPed(src)
    if ped == 0 then return 0.0, 0.0, 0.0 end
    local c = GetEntityCoords(ped)
    return c.x, c.y, c.z
end
local function dist(src, target)
    local x1, y1, z1 = coords(src)
    local x2, y2, z2 = coords(target)
    local dx, dy, dz = x1 - x2, y1 - y2, z1 - z2
    return math.sqrt(dx * dx + dy * dy + dz * dz)
end
local function broadcastPolice(msg, typ, x, y)
    for _, s in ipairs(GetPlayers()) do
        local t = tonumber(s)
        if isPoliceDuty(t) then
            notify(t, msg, typ or 'warning')
            if x and y then TriggerClientEvent('polizei_plus:pursuitBlip', t, x, y, 'Polizei-Einsatz') end
        end
    end
end
local function charName(citizenid)
    local r = MySQL.single.await('SELECT firstname, lastname FROM rp_characters WHERE citizenid = ?', { citizenid })
    if r then return (r.firstname or '?') .. ' ' .. (r.lastname or '') end
    return citizenid or '?'
end

-- Uebersicht / Menue-Einstieg (Menuepunkte in rp_menu_items, dunkel/orange)
RegisterCommand('polizei', function(src)
    if not isPoliceDuty(src) then notify(src, 'Nur Polizei im Dienst. /dienst, dann /polizei', 'error') return end
    local open = MySQL.scalar.await("SELECT COUNT(*) FROM rp_dispatch_calls WHERE agency = 'police' AND status = 'offen'") or 0
    local warrants = MySQL.scalar.await('SELECT COUNT(*) FROM rp_warrants WHERE active = 1') or 0
    local arrests = MySQL.scalar.await("SELECT COUNT(*) FROM rp_police_arrests WHERE status = 'festgenommen'") or 0
    notify(src, ('Offene 110-Einsaetze: %s | Haftbefehle: %s | Festgenommene: %s'):format(open, warrants, arrests))
    notify(src, '/leitstelle110 | /kontrolle ID GRUND | /festnahme ID GRUND | /akte NAME | /streife start | /kamera liste | /panik')
end, false)

-- Leitstelle 110: Prioritaets-Warteschlange, Eskalation, naechste Einheit
RegisterCommand('leitstelle110', function(src, args)
    if not isPoliceDuty(src) then notify(src, 'Nur Polizei im Dienst.', 'error') return end
    if args[1] == 'prio' and args[2] and args[3] then
        local prio = math.max(1, math.min(3, tonumber(args[3]) or 2))
        local changed = MySQL.update.await("UPDATE rp_dispatch_calls SET priority = ? WHERE id = ? AND agency = 'police' AND status IN ('offen','angenommen')",
            { prio, tonumber(args[2]) or 0 })
        notify(src, changed and changed > 0 and ('Einsatz #' .. args[2] .. ' Prioritaet ' .. prio .. ' (1=hoch).') or 'Einsatz nicht gefunden.',
            changed and changed > 0 and 'success' or 'error')
        return
    end
    if args[1] == 'eskalieren' and args[2] then
        local call = MySQL.single.await("SELECT * FROM rp_dispatch_calls WHERE id = ? AND agency = 'police'", { tonumber(args[2]) or 0 })
        if not call then notify(src, 'Einsatz nicht gefunden.', 'error') return end
        MySQL.update.await('UPDATE rp_dispatch_calls SET priority = 1 WHERE id = ?', { call.id })
        broadcastPolice(('ESKALATION Einsatz #%d: %s'):format(call.id, call.description), 'error', call.x, call.y)
        return
    end
    local calls = MySQL.query.await([[SELECT *, TIMESTAMPDIFF(MINUTE, created_at, NOW()) AS age_min
        FROM rp_dispatch_calls WHERE agency = 'police' AND status IN ('offen','angenommen')
        ORDER BY priority, created_at LIMIT 10]]) or {}
    notify(src, 'Leitstelle 110 – offene Einsaetze: ' .. #calls .. ' (Prio 1 zuerst)')
    for _, c in ipairs(calls) do
        local quelle = c.source == 'npc_zeuge' and 'NPC-Zeuge' or (c.source == 'fehlalarm' and 'Fehlalarm?' or 'Spieler/Alarm')
        notify(src, ('#%d P%d [%s] %s, %s Min.: %s'):format(c.id, c.priority, quelle, c.city_name or 'Eisenach', c.age_min or 0, c.description))
    end
    -- Naechste freie Einheit vorschlagen (Entfernung serverseitig)
    local units = MySQL.query.await("SELECT citizenid FROM rp_dispatch_units WHERE agency = 'police' AND status = 'frei'") or {}
    local best, bestDist
    for _, u in ipairs(units) do
        local us = srcByCitizen(u.citizenid)
        if us and calls[1] then
            local x, y = coords(us)
            local d = math.sqrt((x - calls[1].x) ^ 2 + (y - calls[1].y) ^ 2)
            if not bestDist or d < bestDist then best, bestDist = u.citizenid, d end
        end
    end
    if best then notify(src, ('Naechste freie Einheit zu #%d: %s (ca. %d m). /einsatz annehmen %d'):format(calls[1].id, charName(best), math.floor(bestDist), calls[1].id)) end
    notify(src, '/leitstelle110 prio ID 1-3 | /leitstelle110 eskalieren ID')
end, false)

-- Kontrolle: Personenkontrolle mit Akten-Abgleich (Haftbefehl/Bussgeld/Fuehrerschein)
RegisterCommand('kontrolle', function(src, args)
    if not isPoliceDuty(src) then notify(src, 'Nur Polizei im Dienst.', 'error') return end
    local target = tonumber(args[1]) or 0
    local tc = cid(target)
    if not tc then notify(src, '/kontrolle ID GRUND', 'error') return end
    if dist(src, target) > setting('police_control_distance', 8) then notify(src, 'Zu weit weg fuer eine Kontrolle.', 'error') return end
    table.remove(args, 1)
    local reason = table.concat(args, ' ')
    if reason == '' then reason = 'Allgemeine Verkehrskontrolle' end
    local x, y, z = coords(src)
    local id = MySQL.insert.await('INSERT INTO rp_police_controls (officer_citizenid, subject_citizenid, reason, x, y, z) VALUES (?, ?, ?, ?, ?, ?)',
        { cid(src), tc, reason, x, y, z })
    local warrants = MySQL.scalar.await('SELECT COUNT(*) FROM rp_warrants WHERE citizenid = ? AND active = 1', { tc }) or 0
    local fines = MySQL.scalar.await('SELECT COUNT(*) FROM rp_fines WHERE citizenid = ? AND paid_at IS NULL', { tc }) or 0
    local wanted = MySQL.single.await('SELECT level FROM rp_wanted_levels WHERE citizenid = ?', { tc })
    local lic = MySQL.query.await('SELECT type, points FROM rp_licenses WHERE citizenid = ?', { tc }) or {}
    local licText = #lic == 0 and 'keine' or table.concat((function()
        local t = {} for _, l in ipairs(lic) do t[#t + 1] = l.type .. ' (' .. l.points .. ' P.)' end return t
    end)(), ', ')
    MySQL.update.await('UPDATE rp_police_controls SET result = ? WHERE id = ?',
        { ('Haftbefehle %s, Bussgelder %s, Fahndung %s'):format(warrants, fines, wanted and wanted.level or 0), id })
    notify(src, ('Kontrolle #%d %s: Haftbefehle %s | offene Bussgelder %s | Fahndungsstufe %s | Lizenzen: %s')
        :format(id, charName(tc), warrants, fines, wanted and wanted.level or 0, licText),
        tonumber(warrants) > 0 and 'error' or 'success')
    notify(target, 'Polizeikontrolle: ' .. reason .. '. Bitte stehen bleiben.', 'warning')
end, false)

-- Festnahme mit Handschellen, optional Gerichts-Fall
RegisterCommand('festnahme', function(src, args)
    if not isPoliceDuty(src) then notify(src, 'Nur Polizei im Dienst.', 'error') return end
    local target = tonumber(args[1]) or 0
    local tc = cid(target)
    if not tc then notify(src, '/festnahme ID GRUND', 'error') return end
    if dist(src, target) > setting('police_arrest_distance', 5) then notify(src, 'Zu weit weg fuer eine Festnahme.', 'error') return end
    table.remove(args, 1)
    local reason = table.concat(args, ' ')
    if reason == '' then reason = 'Festnahme' end
    local existing = MySQL.single.await("SELECT id FROM rp_police_arrests WHERE subject_citizenid = ? AND status = 'festgenommen'", { tc })
    if existing then notify(src, 'Person ist schon festgenommen (#' .. existing.id .. ').', 'warning') return end
    local caseId = MySQL.insert.await('INSERT INTO rp_court_cases (defendant_citizenid, charge, status) VALUES (?, ?, ?)',
        { tc, reason, 'offen' })
    local id = MySQL.insert.await('INSERT INTO rp_police_arrests (officer_citizenid, subject_citizenid, reason, case_id) VALUES (?, ?, ?, ?)',
        { cid(src), tc, reason, caseId })
    TriggerClientEvent('polizei_plus:cuff', target, true)
    notify(src, ('Festnahme #%d: %s. Gerichts-Fall #%d angelegt. /durchsuchen %d, /haft %d MIN KAUTION, /entfesseln %d')
        :format(id, charName(tc), caseId, target, target, target), 'success')
    notify(target, 'Du bist festgenommen: ' .. reason .. '. Gerichts-Fall #' .. caseId, 'error')
    broadcastPolice(('Festnahme: %s (%s) durch %s'):format(charName(tc), reason, charName(cid(src))), 'inform')
end, false)

RegisterCommand('entfesseln', function(src, args)
    if not isPoliceDuty(src) then notify(src, 'Nur Polizei im Dienst.', 'error') return end
    local target = tonumber(args[1]) or 0
    local tc = cid(target)
    if not tc then notify(src, '/entfesseln ID', 'error') return end
    MySQL.update.await("UPDATE rp_police_arrests SET status = 'freigelassen', released_at = CURRENT_TIMESTAMP WHERE subject_citizenid = ? AND status = 'festgenommen'", { tc })
    TriggerClientEvent('polizei_plus:cuff', target, false)
    notify(src, charName(tc) .. ' entfesselt/freigelassen.', 'success')
    notify(target, 'Du wurdest freigelassen.', 'success')
end, false)

-- Durchsuchung nur bei Festnahme, Ergebnis in Akte/Beweiskette
RegisterCommand('durchsuchen', function(src, args)
    if not isPoliceDuty(src) then notify(src, 'Nur Polizei im Dienst.', 'error') return end
    local target = tonumber(args[1]) or 0
    local tc = cid(target)
    if not tc then notify(src, '/durchsuchen ID (nur Festgenommene)', 'error') return end
    if dist(src, target) > setting('police_arrest_distance', 5) then notify(src, 'Zu weit weg.', 'error') return end
    local arrest = MySQL.single.await("SELECT * FROM rp_police_arrests WHERE subject_citizenid = ? AND status = 'festgenommen' ORDER BY id DESC LIMIT 1", { tc })
    if not arrest then notify(src, 'Durchsuchung nur nach Festnahme (/festnahme).', 'error') return end
    local extra = MySQL.query.await('SELECT item_key, amount FROM rp_inventory_extra WHERE citizenid = ? AND amount > 0 LIMIT 20', { tc }) or {}
    local wanted = MySQL.single.await('SELECT level, reason FROM rp_wanted_levels WHERE citizenid = ?', { tc })
    local summary = #extra == 0 and 'keine Zusatz-Items' or table.concat((function()
        local t = {} for _, e in ipairs(extra) do t[#t + 1] = e.item_key .. ' x' .. e.amount end return t
    end)(), ', ')
    MySQL.insert.await('INSERT INTO rp_evidence_chain (evidence_id, case_id, action, actor_citizenid, note) VALUES (NULL, ?, ?, ?, ?)',
        { arrest.case_id, 'durchsuchung', cid(src), summary })
    notify(src, ('Durchsuchung %s: %s | Fahndung: %s'):format(charName(tc), summary,
        wanted and (wanted.level .. ' (' .. (wanted.reason or '') .. ')') or 'keine'))
    notify(target, 'Du wirst durchsucht.', 'warning')
end, false)

-- MDT-Akte: alles zu einer Person auf einen Blick
RegisterCommand('akte', function(src, args)
    if not isPoliceDuty(src) then notify(src, 'Nur Polizei im Dienst.', 'error') return end
    local name = args[1]
    if not name then notify(src, '/akte NACHNAME', 'error') return end
    local rows = MySQL.query.await('SELECT * FROM rp_characters WHERE lastname LIKE ? OR firstname LIKE ? LIMIT 5',
        { '%' .. name .. '%', '%' .. name .. '%' }) or {}
    if #rows == 0 then notify(src, 'Keine Akte gefunden.', 'error') return end
    for _, r in ipairs(rows) do
        local warrants = MySQL.scalar.await('SELECT COUNT(*) FROM rp_warrants WHERE citizenid = ? AND active = 1', { r.citizenid }) or 0
        local fines = MySQL.scalar.await('SELECT COUNT(*) FROM rp_fines WHERE citizenid = ? AND paid_at IS NULL', { r.citizenid }) or 0
        local controls = MySQL.scalar.await('SELECT COUNT(*) FROM rp_police_controls WHERE subject_citizenid = ?', { r.citizenid }) or 0
        local arrests = MySQL.scalar.await('SELECT COUNT(*) FROM rp_police_arrests WHERE subject_citizenid = ?', { r.citizenid }) or 0
        local cases = MySQL.query.await('SELECT id, charge, status FROM rp_court_cases WHERE defendant_citizenid = ? ORDER BY id DESC LIMIT 3', { r.citizenid }) or {}
        local notes = MySQL.query.await('SELECT note FROM rp_mdt_notes WHERE subject_citizenid = ? ORDER BY id DESC LIMIT 3', { r.citizenid }) or {}
        notify(src, ('AKTE %s %s | Job %s | Haftbefehle %s | Bussgelder %s | Kontrollen %s | Festnahmen %s')
            :format(r.firstname, r.lastname, r.job, warrants, fines, controls, arrests))
        for _, c in ipairs(cases) do notify(src, ('Fall #%d [%s]: %s'):format(c.id, c.status, c.charge)) end
        for _, n in ipairs(notes) do notify(src, 'MDT-Notiz: ' .. n.note) end
    end
end, false)

-- Beweiskette / Asservaten: versiegeln, uebergeben, Verlauf
RegisterCommand('asservat', function(src, args)
    if not isPoliceDuty(src) then notify(src, 'Nur Polizei im Dienst.', 'error') return end
    if args[1] == 'liste' then
        local rows = MySQL.query.await('SELECT * FROM rp_evidence ORDER BY id DESC LIMIT 10') or {}
        notify(src, 'Asservaten (letzte 10): ' .. #rows)
        for _, e in ipairs(rows) do
            notify(src, ('#%d %s | Fall %s | gesichert von %s'):format(e.id, e.label, e.case_id or '-', charName(e.secured_by)))
        end
        return
    end
    if args[1] == 'verlauf' and args[2] then
        local rows = MySQL.query.await('SELECT * FROM rp_evidence_chain WHERE evidence_id = ? ORDER BY id', { tonumber(args[2]) or 0 }) or {}
        notify(src, 'Beweiskette #' .. args[2] .. ': ' .. #rows .. ' Schritte')
        for _, r in ipairs(rows) do notify(src, r.action .. ' durch ' .. charName(r.actor_citizenid) .. ': ' .. (r.note or '')) end
        return
    end
    if (args[1] == 'versiegeln' or args[1] == 'uebergeben') and args[2] then
        local action = args[1]
        local evId = tonumber(args[2]) or 0
        table.remove(args, 1); table.remove(args, 1)
        local ev = MySQL.single.await('SELECT * FROM rp_evidence WHERE id = ?', { evId })
        if not ev then notify(src, 'Beweisstueck nicht gefunden (/beweis, /asservat liste).', 'error') return end
        MySQL.insert.await('INSERT INTO rp_evidence_chain (evidence_id, case_id, action, actor_citizenid, note) VALUES (?, ?, ?, ?, ?)',
            { evId, ev.case_id, action, cid(src), table.concat(args, ' ') })
        notify(src, ('Asservat #%d %s: %s'):format(evId, ev.label, action), 'success')
        return
    end
    notify(src, '/asservat liste | /asservat versiegeln ID NOTIZ | /asservat uebergeben ID AN | /asservat verlauf ID')
end, false)

-- Stadt-Kameras (Mega-Server-Idee eigenstaendig): Treffer zu Einsaetzen/Zeugen
RegisterCommand('kamera', function(src, args)
    if not isPoliceDuty(src) then notify(src, 'Nur Polizei im Dienst.', 'error') return end
    if args[1] == 'einsatz' and args[2] then
        local call = MySQL.single.await('SELECT * FROM rp_dispatch_calls WHERE id = ?', { tonumber(args[2]) or 0 })
        if not call then notify(src, 'Einsatz nicht gefunden.', 'error') return end
        local radius = setting('police_camera_radius', 350)
        local cams = MySQL.query.await([[SELECT *, SQRT(POW(x - ?, 2) + POW(y - ?, 2)) AS dist_m
            FROM rp_police_cameras WHERE active = 1 HAVING dist_m <= ? ORDER BY dist_m LIMIT 5]],
            { call.x, call.y, radius }) or {}
        notify(src, ('Kameras zu Einsatz #%d (Radius %d m): %d'):format(call.id, radius, #cams))
        for _, c in ipairs(cams) do
            notify(src, ('%s (%s, %d m) – Aufzeichnung angefordert, Akte Fall/Einsatz #%d'):format(c.label, c.city_name, math.floor(c.dist_m), call.id))
            MySQL.insert.await('INSERT INTO rp_evidence_chain (evidence_id, case_id, action, actor_citizenid, note) VALUES (NULL, NULL, ?, ?, ?)',
                { 'kamera_auswertung', cid(src), c.label .. ' Einsatz #' .. call.id })
        end
        if #cams == 0 then notify(src, 'Keine Kamera in der Naehe – NPC-Zeugen bleiben Hauptquelle (/zeugen).') end
        return
    end
    local cams = MySQL.query.await('SELECT * FROM rp_police_cameras WHERE active = 1 ORDER BY city_name, label LIMIT 20') or {}
    notify(src, 'Stadt-Kameras aktiv: ' .. #cams .. ' | /kamera einsatz ID')
    for _, c in ipairs(cams) do notify(src, c.city_name .. ': ' .. c.label) end
end, false)

-- Verfolgung: Start/Stop, Funk an alle Einheiten, Blip-Updates
RegisterCommand('verfolgung', function(src, args)
    if not isPoliceDuty(src) then notify(src, 'Nur Polizei im Dienst.', 'error') return end
    if args[1] == 'start' and args[2] then
        local target = tonumber(args[2]) or 0
        local tc = cid(target)
        if not tc then notify(src, '/verfolgung start ID GRUND', 'error') return end
        table.remove(args, 1); table.remove(args, 1)
        local reason = table.concat(args, ' ')
        if reason == '' then reason = 'Flucht vor Kontrolle' end
        local x, y = coords(target)
        local id = MySQL.insert.await('INSERT INTO rp_police_pursuits (officer_citizenid, subject_citizenid, reason) VALUES (?, ?, ?)',
            { cid(src), tc, reason })
        broadcastPolice(('VERFOLGUNG #%d: %s – %s. Alle Einheiten unterstuetzen!'):format(id, charName(tc), reason), 'error', x, y)
        -- Blip-Updates alle 10 Sek., solange Verfolgung offen und Ziel online
        CreateThread(function()
            for _ = 1, 30 do
                Wait(10000)
                local row = MySQL.single.await("SELECT status FROM rp_police_pursuits WHERE id = ?", { id })
                if not row or row.status ~= 'aktiv' then break end
                local ts = srcByCitizen(tc)
                if not ts then break end
                local tx, ty = coords(ts)
                broadcastPolice(('Verfolgung #%d: %s gesichtet.'):format(id, charName(tc)), 'warning', tx, ty)
            end
        end)
        return
    end
    if args[1] == 'stop' then
        local result = args[2] or 'abgebrochen'
        local changed = MySQL.update.await([[UPDATE rp_police_pursuits SET status = ?, ended_at = CURRENT_TIMESTAMP
            WHERE officer_citizenid = ? AND status = 'aktiv']], { result, cid(src) })
        if changed and changed > 0 then
            broadcastPolice('Verfolgung beendet: ' .. result .. ' (' .. charName(cid(src)) .. ')', 'success')
        else
            notify(src, 'Keine aktive Verfolgung von dir.', 'warning')
        end
        return
    end
    notify(src, '/verfolgung start ID GRUND | /verfolgung stop festgenommen|entkommen|abgebrochen')
end, false)

-- Streife mit Checkpoints aus SQL, Bonus in Spielgeld
RegisterCommand('streife', function(src, args)
    if not isPoliceDuty(src) then notify(src, 'Nur Polizei im Dienst.', 'error') return end
    local citizenid = cid(src)
    if args[1] == 'start' then
        local active = MySQL.single.await("SELECT id FROM rp_police_patrols WHERE officer_citizenid = ? AND status = 'aktiv'", { citizenid })
        if active then notify(src, 'Streife laeuft schon (#' .. active.id .. '). /streife checkpoint', 'warning') return end
        local id = MySQL.insert.await('INSERT INTO rp_police_patrols (officer_citizenid) VALUES (?)', { citizenid })
        local points = MySQL.query.await('SELECT * FROM rp_police_checkpoints WHERE active = 1 ORDER BY sort_order LIMIT 8') or {}
        notify(src, 'Streife #' .. id .. ' gestartet. Checkpoints: ' .. #points, 'success')
        for _, p in ipairs(points) do notify(src, p.city_name .. ': ' .. p.label) end
        if points[1] then TriggerClientEvent('polizei_plus:waypoint', src, points[1].x, points[1].y) end
        return
    end
    if args[1] == 'checkpoint' then
        local patrol = MySQL.single.await("SELECT * FROM rp_police_patrols WHERE officer_citizenid = ? AND status = 'aktiv' ORDER BY id DESC LIMIT 1", { citizenid })
        if not patrol then notify(src, 'Keine aktive Streife. /streife start', 'error') return end
        local x, y = coords(src)
        local radius = setting('police_checkpoint_radius', 60)
        local point = MySQL.single.await([[SELECT *, SQRT(POW(x - ?, 2) + POW(y - ?, 2)) AS dist_m
            FROM rp_police_checkpoints WHERE active = 1 HAVING dist_m <= ? ORDER BY dist_m LIMIT 1]], { x, y, radius })
        if not point then notify(src, 'Kein Checkpoint in der Naehe (Radius ' .. radius .. ' m).', 'warning') return end
        local done = MySQL.query.await('SELECT checkpoint_key FROM rp_police_patrol_points WHERE patrol_id = ?', { patrol.id }) or {}
        for _, d in ipairs(done) do
            if d.checkpoint_key == point.checkpoint_key then notify(src, 'Checkpoint schon abgehakt: ' .. point.label, 'warning') return end
        end
        MySQL.insert.await('INSERT INTO rp_police_patrol_points (patrol_id, checkpoint_key) VALUES (?, ?)', { patrol.id, point.checkpoint_key })
        local total = MySQL.scalar.await('SELECT COUNT(*) FROM rp_police_patrol_points WHERE patrol_id = ?', { patrol.id }) or 0
        notify(src, ('Checkpoint %s abgehakt (%s). /streife ende fuer Bonus.'):format(point.label, total), 'success')
        return
    end
    if args[1] == 'ende' then
        local patrol = MySQL.single.await("SELECT * FROM rp_police_patrols WHERE officer_citizenid = ? AND status = 'aktiv' ORDER BY id DESC LIMIT 1", { citizenid })
        if not patrol then notify(src, 'Keine aktive Streife.', 'warning') return end
        local total = tonumber(MySQL.scalar.await('SELECT COUNT(*) FROM rp_police_patrol_points WHERE patrol_id = ?', { patrol.id }) or 0)
        local bonus = total * setting('police_patrol_bonus_per_checkpoint', 40)
        MySQL.update.await("UPDATE rp_police_patrols SET status = 'fertig', checkpoints_done = ?, bonus = ?, ended_at = CURRENT_TIMESTAMP WHERE id = ?",
            { total, bonus, patrol.id })
        if bonus > 0 then
            MySQL.update.await('UPDATE rp_accounts SET balance = balance + ? WHERE citizenid = ?', { bonus, citizenid })
            local acc = MySQL.single.await('SELECT balance FROM rp_accounts WHERE citizenid = ?', { citizenid })
            MySQL.insert.await('INSERT INTO rp_transactions (citizenid, type, amount, balance_after, reason) VALUES (?, ?, ?, ?, ?)',
                { citizenid, 'einzahlung', bonus, acc and acc.balance or bonus, 'Streifen-Bonus Polizei' })
        end
        notify(src, ('Streife beendet: %d Checkpoints, Bonus %.2f Euro aufs Konto.'):format(total, bonus), 'success')
        return
    end
    notify(src, '/streife start | /streife checkpoint | /streife ende')
end, false)

-- Panikknopf: Notfall-Funk an alle Einheiten mit Position
RegisterCommand('panik', function(src)
    if not isPoliceDuty(src) then notify(src, 'Nur Polizei im Dienst.', 'error') return end
    local x, y, z = coords(src)
    MySQL.insert.await('INSERT INTO rp_dispatch_calls (agency, caller_citizenid, description, priority, x, y, z, source) VALUES (?, ?, ?, 1, ?, ?, ?, ?)',
        { 'police', cid(src), 'PANIKKNOPF: Beamter braucht sofort Unterstuetzung!', x, y, z, 'alarm' })
    broadcastPolice(('PANIKKNOPF: %s braucht sofort Unterstuetzung!'):format(charName(cid(src))), 'error', x, y)
    notify(src, 'Panikknopf ausgeloest. Unterstuetzung ist unterwegs.', 'warning')
end, false)
