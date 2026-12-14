-- Spieldaten aus SQL (eisenach_db-Cache), Reload per /dbreload
CreateThread(function() while not exports.eisenach_db:IsReady() do Wait(100) end Config = exports.eisenach_db:GetConfig('eisenach_behoerden') end)
AddEventHandler('eisenach_db:reloaded', function() Config = exports.eisenach_db:GetConfig('eisenach_behoerden') end)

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
    return p and p.PlayerData.job and p.PlayerData.job.name or 'arbeitslos'
end
local function agencyOfJob(job)
    for agency, jobs in pairs(Config.AgencyJobs) do
        for _, j in ipairs(jobs) do if j == job then return agency end end
    end
    return nil
end
local function onDuty(src, agency)
    local citizenid = cid(src); if not citizenid then return false end
    local row = MySQL.single.await('SELECT pj.on_duty FROM rp_player_jobs pj WHERE pj.citizenid = ? AND pj.on_duty = 1', { citizenid })
    return row ~= nil and agencyOfJob(jobOf(src)) == agency
end
local function srcByCitizen(citizenid)
    for _, s in ipairs(GetPlayers()) do
        if cid(tonumber(s)) == citizenid then return tonumber(s) end
    end
    return nil
end
-- v5: Notruf-Stadt aus SQL-Stadtgebieten (rp_cities) + zustaendige Stelle
-- aus rp_city_services (Gotha: Polizeiinspektion/Helios Klinikum Gotha).
local function cityAt(x, y)
    local best, bestDist
    for _, c in ipairs(Config.Cities or {}) do
        local dx, dy = x - c.x, y - c.y
        local dist = math.sqrt(dx * dx + dy * dy)
        if not bestDist or dist < bestDist then best, bestDist = c, dist end
    end
    if not best then return { key = 'eisenach', name = 'Eisenach' }, false end
    return best, bestDist <= (best.radius or 1000)
end
local function stationFor(cityKey, agency)
    for _, cs in ipairs(Config.CityServices or {}) do
        if cs.city == cityKey and cs.agency == agency then return cs.label end
    end
    return agency == 'police' and 'Polizei Eisenach' or 'Rettungsdienst Eisenach'
end
-- Leitstelle im Handy uebernehmen/abgeben (SQL)
RegisterCommand('leitstelle', function(src, args)
    local citizenid = cid(src); local agency = agencyOfJob(jobOf(src))
    if args[1] == 'uebernehmen' or args[1] == 'übernehmen' then
        if not agency or not onDuty(src, agency) then notify(src, 'Nur Polizei/Rettung/Feuerwehr im Dienst.', 'error') return end
        local current = MySQL.single.await('SELECT * FROM rp_dispatchers WHERE agency = ?', { agency })
        if current and current.citizenid ~= citizenid then
            notify(src, 'Leitstelle ist schon besetzt (' .. current.citizenid .. ').', 'warning') return
        end
        MySQL.insert.await('INSERT INTO rp_dispatchers (agency, citizenid) VALUES (?, ?) ON DUPLICATE KEY UPDATE citizenid = VALUES(citizenid), since = CURRENT_TIMESTAMP',
            { agency, citizenid })
        notify(src, 'Du bist jetzt die Leitstelle (' .. agency .. '). Notrufe kommen bei dir an.', 'success')
        log('leitstelle', citizenid, 'uebernommen: ' .. agency)
    elseif args[1] == 'abgeben' then
        MySQL.update.await('DELETE FROM rp_dispatchers WHERE agency = ? AND citizenid = ?', { agency, citizenid })
        notify(src, 'Leitstelle abgegeben.')
    else
        local rows = MySQL.query.await('SELECT * FROM rp_dispatchers') or {}
        if #rows == 0 then notify(src, 'Keine Leitstelle besetzt. /leitstelle uebernehmen') end
        for _, r in ipairs(rows) do notify(src, 'Leitstelle ' .. r.agency .. ': ' .. r.citizenid) end
        local calls = MySQL.query.await("SELECT * FROM rp_dispatch_calls WHERE status = 'offen' ORDER BY priority, id LIMIT 10") or {}
        notify(src, 'Offene Einsaetze: ' .. #calls .. '. /einsatz annehmen ID, /einsatz status frei|einsatz|pause')
        for _, c in ipairs(calls) do
            local quelle = c.source == 'npc_zeuge' and 'NPC-Zeuge' or (c.source == 'fehlalarm' and 'Fehlalarm?' or (c.source == 'alarm' and 'Alarm' or 'Spieler'))
            notify(src, ('#%d [%s] %s %s: %s'):format(c.id, quelle, c.agency, c.city_name or 'Eisenach', c.description))
        end
    end
end, false)
local function scheduleRingTimeout(callId, callerCitizenid)
    SetTimeout((Config.RingSeconds or 25) * 1000, function()
        local changed = MySQL.update.await([[UPDATE rp_phone_calls SET status = 'verpasst', ended_at = CURRENT_TIMESTAMP
            WHERE id = ? AND status = 'klingelt']], { callId })
        if changed and changed > 0 then
            local callerSrc = srcByCitizen(callerCitizenid)
            if callerSrc then
                TriggerClientEvent('eisenach_behoerden:callState', callerSrc, 'Anruf nicht angenommen.', 'ended')
            end
        end
    end)
end
local function isBusy(citizenid)
    local count = MySQL.scalar.await([[SELECT COUNT(*) FROM rp_phone_calls
        WHERE status IN ('klingelt', 'verbunden')
          AND (from_citizenid = ? OR to_citizenid = ?)]], { citizenid, citizenid }) or 0
    return tonumber(count) > 0
end
-- Anruf an 110/112: kommt bei der Leitstelle an, sonst alle Diensthabenden
local function emergencyCall(src, number, description)
    local citizenid = cid(src); if not citizenid then return end
    if not cooldown(src, 'notruf', 20) then notify(src, 'Bitte kurz warten.', 'warning') return end
    local info = Config.Agencies[number]
    local c = GetEntityCoords(GetPlayerPed(src))
    local city, insideCity = cityAt(c.x, c.y)
    local cityLabel = city.name .. (insideCity and '' or (' ' .. (Config.OutskirtsSuffix or 'Umland')))
    local station = stationFor(city.key, info.agency)
    local text = description ~= '' and description or ('Notruf ' .. number)
    local callId = MySQL.insert.await(
        'INSERT INTO rp_dispatch_calls (agency, caller_citizenid, description, priority, x, y, z, city_key, city_name, station_label) VALUES (?, ?, ?, 1, ?, ?, ?, ?, ?, ?)',
        { info.agency, citizenid, '[' .. cityLabel .. '] ' .. text, c.x, c.y, c.z, city.key, cityLabel, station })
    local phoneCallId = MySQL.insert.await('INSERT INTO rp_phone_calls (from_citizenid, to_number, agency, status) VALUES (?, ?, ?, ?)',
        { citizenid, number, info.agency, 'klingelt' })
    notify(src, 'Notruf ' .. number .. ' (' .. cityLabel .. ') wird verbunden: ' .. station .. ' ... Einsatz #' .. callId)
    local dispatcher = MySQL.single.await('SELECT * FROM rp_dispatchers WHERE agency = ?', { info.agency })
    local rang = 0
    if dispatcher then
        local ds = srcByCitizen(dispatcher.citizenid)
        if ds then
            TriggerClientEvent('eisenach_behoerden:ring', ds, GetPlayerName(src) or citizenid, number, phoneCallId, cityLabel .. ' - ' .. station)
            rang = rang + 1
        end
    end
    if rang == 0 then
        for _, s in ipairs(GetPlayers()) do
            local t = tonumber(s)
            if onDuty(t, info.agency) then
                TriggerClientEvent('eisenach_behoerden:ring', t, GetPlayerName(src) or citizenid, number, phoneCallId, cityLabel .. ' - ' .. station)
                rang = rang + 1
            end
        end
    end
    if rang == 0 then
        notify(src, 'Gerade ist keine Einheit im Dienst. Dein Notruf wurde als Einsatz #' .. callId .. ' gespeichert.', 'warning')
        MySQL.update.await("UPDATE rp_phone_calls SET status = 'verpasst', ended_at = CURRENT_TIMESTAMP WHERE id = ? AND status = 'klingelt'", { phoneCallId })
    end
    if rang > 0 then scheduleRingTimeout(phoneCallId, citizenid) end
    TriggerEvent('eisenach_extras:dispatchAlarm', { callId = callId, agency = info.agency, number = number,
        description = text, priority = 1, x = c.x, y = c.y, z = c.z, cityKey = city.key, source = 'leitstelle' })
    log('notruf', citizenid, number .. ' ' .. cityLabel .. ' Einsatz #' .. callId .. ' ' .. station)
end
RegisterCommand('110', function(src, args) emergencyCall(src, '110', table.concat(args, ' ')) end, false)
RegisterCommand('112', function(src, args) emergencyCall(src, '112', table.concat(args, ' ')) end, false)
RegisterCommand('notruf', function(src, args)
    local number = args[1] == '112' and '112' or '110'
    if args[1] == '110' or args[1] == '112' then table.remove(args, 1) end
    emergencyCall(src, number, table.concat(args, ' '))
end, false)
-- Handy-Anrufe allgemein
RegisterCommand('anrufen', function(src, args)
    local number = args[1] or ''
    if number == '110' or number == '112' then emergencyCall(src, number, '') return end
    local citizenid = cid(src); if not citizenid then return end
    -- SIM-Regel: ohne SIM/Prepaid-Guthaben keine ausgehenden Anrufe (Notruf immer)
    local simOk, simReason = true, nil
    local okExport, a, b = pcall(function() return exports.eisenach_player:CanUsePhone(citizenid, 'call') end)
    if okExport then simOk, simReason = a, b end
    if not simOk then notify(src, simReason or 'Keine SIM-Karte.', 'error') return end
    if not cooldown(src, 'anrufen', 10) then notify(src, 'Bitte kurz warten.', 'warning') return end
    local target = MySQL.single.await('SELECT citizenid FROM rp_characters WHERE phone = ?', { number })
    if not target then notify(src, 'Nummer nicht vergeben.', 'error') return end
    if target.citizenid == citizenid then notify(src, 'Du kannst dich nicht selbst anrufen.', 'error') return end
    if isBusy(citizenid) then notify(src, 'Du bist schon in einem Anruf. /auflegen', 'warning') return end
    if isBusy(target.citizenid) then notify(src, 'Teilnehmer ist besetzt.', 'warning') return end
    local ts = srcByCitizen(target.citizenid)
    local phoneCallId = MySQL.insert.await('INSERT INTO rp_phone_calls (from_citizenid, to_number, to_citizenid, status) VALUES (?, ?, ?, ?)',
        { citizenid, number, target.citizenid, ts and 'klingelt' or 'verpasst' })
    if ts then
        TriggerClientEvent('eisenach_behoerden:ring', ts, GetPlayerName(src) or citizenid, number, phoneCallId)
        scheduleRingTimeout(phoneCallId, citizenid)
        notify(src, 'Es klingelt ... /auflegen zum Abbrechen')
    else
        notify(src, 'Teilnehmer nicht erreichbar.', 'warning')
    end
end, false)
RegisterCommand('annehmen', function(src)
    local citizenid = cid(src); local agency = agencyOfJob(jobOf(src))
    local call = MySQL.single.await([[SELECT * FROM rp_phone_calls WHERE status = 'klingelt'
        AND (to_citizenid = ? OR agency = ?) ORDER BY id DESC LIMIT 1]], { citizenid, agency })
    if not call then notify(src, 'Kein eingehender Anruf.') return end
    local claimed = MySQL.update.await([[UPDATE rp_phone_calls SET status = 'verbunden', to_citizenid = ?
        WHERE id = ? AND status = 'klingelt']], { citizenid, call.id })
    if not claimed or claimed == 0 then notify(src, 'Anruf wurde schon angenommen oder beendet.', 'warning') return end
    local callerSrc = srcByCitizen(call.from_citizenid)
    notify(src, 'Verbunden. Sprich ueber Voice-Chat. /auflegen zum Beenden.', 'success')
    TriggerClientEvent('eisenach_behoerden:callState', src, 'Verbunden - Voice-Chat aktiv. /auflegen', 'connected')
    if callerSrc then TriggerClientEvent('eisenach_behoerden:callState', callerSrc, 'Leitstelle/Teilnehmer hat angenommen. Voice-Chat aktiv. /auflegen', 'connected') end
end, false)
RegisterCommand('ablehnen', function(src)
    local citizenid = cid(src); local agency = agencyOfJob(jobOf(src))
    local call = MySQL.single.await([[SELECT * FROM rp_phone_calls WHERE status = 'klingelt'
        AND (to_citizenid = ? OR agency = ?) ORDER BY id DESC LIMIT 1]], { citizenid, agency })
    if not call then notify(src, 'Kein eingehender Anruf.') return end
    local changed = MySQL.update.await([[UPDATE rp_phone_calls SET status = 'abgelehnt', ended_at = CURRENT_TIMESTAMP
        WHERE id = ? AND status = 'klingelt']], { call.id })
    TriggerClientEvent('eisenach_behoerden:callState', src, 'Anruf abgelehnt.', 'ended')
    if changed and changed > 0 then
        local callerSrc = srcByCitizen(call.from_citizenid)
        if callerSrc then TriggerClientEvent('eisenach_behoerden:callState', callerSrc, 'Anruf wurde abgelehnt.', 'ended') end
    end
    notify(src, 'Anruf abgelehnt.')
end, false)
RegisterCommand('auflegen', function(src)
    local citizenid = cid(src)
    local call = MySQL.single.await([[SELECT *, TIMESTAMPDIFF(SECOND, started_at, NOW()) AS duration_sec
        FROM rp_phone_calls WHERE status IN ('klingelt', 'verbunden')
        AND (from_citizenid = ? OR to_citizenid = ?) ORDER BY id DESC LIMIT 1]], { citizenid, citizenid })
    if not call then notify(src, 'Kein aktiver Anruf.') return end
    local changed = MySQL.update.await([[UPDATE rp_phone_calls SET status = 'beendet', ended_at = CURRENT_TIMESTAMP
        WHERE id = ? AND status IN ('klingelt', 'verbunden')]], { call.id })
    TriggerClientEvent('eisenach_behoerden:callState', src, 'Aufgelegt.', 'ended')
    if changed and changed > 0 then
        if not call.agency then
            pcall(function() exports.eisenach_player:ChargeCall(call.from_citizenid, call.duration_sec or 60) end)
        end
        local otherCitizen = call.from_citizenid == citizenid and call.to_citizenid or call.from_citizenid
        local otherSrc = otherCitizen and srcByCitizen(otherCitizen)
        if otherSrc then
            TriggerClientEvent('eisenach_behoerden:callState', otherSrc,
                'Gegenueber hat aufgelegt. Dauer ca. ' .. (call.duration_sec or 0) .. ' Sek.', 'ended')
        end
    end
    notify(src, 'Aufgelegt. Dauer ca. ' .. (call.duration_sec or 0) .. ' Sek.')
end, false)
RegisterCommand('anrufe', function(src)
    local citizenid = cid(src); if not citizenid then return end
    local rows = MySQL.query.await('SELECT * FROM rp_phone_calls WHERE from_citizenid = ? OR to_citizenid = ? ORDER BY id DESC LIMIT 8', { citizenid, citizenid }) or {}
    local missed = MySQL.scalar.await([[SELECT COUNT(*) FROM rp_phone_calls
        WHERE to_citizenid = ? AND status = 'verpasst']], { citizenid }) or 0
    notify(src, 'Letzte Anrufe: ' .. #rows .. ' | Verpasst gesamt: ' .. missed)
    for _, r in ipairs(rows) do notify(src, r.to_number .. ' - ' .. r.status) end
end, false)
-- Einsaetze / Einheitenstatus
RegisterCommand('einsatz', function(src, args)
    local citizenid = cid(src); local agency = agencyOfJob(jobOf(src))
    if not agency then notify(src, 'Nur Behoerden.', 'error') return end
    if args[1] == 'annehmen' then
        local id = tonumber(args[2]) or 0
        local call = MySQL.single.await('SELECT * FROM rp_dispatch_calls WHERE id = ?', { id })
        if not call then notify(src, 'Einsatz nicht gefunden.', 'error') return end
        MySQL.update.await("UPDATE rp_dispatch_calls SET status = 'angenommen', assigned_citizenid = ? WHERE id = ?", { citizenid, id })
        MySQL.insert.await('INSERT INTO rp_dispatch_units (citizenid, agency, status, call_id) VALUES (?, ?, ?, ?) ON DUPLICATE KEY UPDATE status = VALUES(status), call_id = VALUES(call_id)',
            { citizenid, agency, 'einsatz', id })
        TriggerClientEvent('eisenach_behoerden:waypoint', src, call.x, call.y)
        local quelle = call.source == 'npc_zeuge' and 'NPC-Zeuge' or (call.source == 'fehlalarm' and 'Fehlalarm?' or (call.source == 'alarm' and 'Alarm' or 'Spieler'))
        notify(src, 'Einsatz #' .. id .. ' [' .. quelle .. '] angenommen (' .. (call.city_name or 'Eisenach')
            .. (call.station_label and call.station_label ~= '' and (', ' .. call.station_label) or '') .. ').', 'success')
    elseif args[1] == 'status' and args[2] then
        MySQL.insert.await('INSERT INTO rp_dispatch_units (citizenid, agency, status) VALUES (?, ?, ?) ON DUPLICATE KEY UPDATE status = VALUES(status)',
            { citizenid, agency, args[2] })
        notify(src, 'Status: ' .. args[2], 'success')
    elseif args[1] == 'fertig' then
        MySQL.update.await("UPDATE rp_dispatch_calls SET status = 'fertig' WHERE assigned_citizenid = ? AND status = 'angenommen'", { citizenid })
        MySQL.update.await("UPDATE rp_dispatch_units SET status = 'frei', call_id = NULL WHERE citizenid = ?", { citizenid })
        notify(src, 'Einsatz abgeschlossen.', 'success')
    else
        notify(src, '/einsatz annehmen ID | /einsatz status frei|einsatz|pause | /einsatz fertig')
    end
end, false)
-- MDT (eigenstaendig, SQL)
RegisterCommand('mdt', function(src, args)
    local job = jobOf(src)
    if job ~= 'police' and job ~= 'ambulance' and job ~= 'feuerwehr' then notify(src, 'Nur Behoerden.', 'error') return end
    if args[1] == 'buerger' and args[2] then
        local rows = MySQL.query.await('SELECT * FROM rp_characters WHERE lastname LIKE ? OR firstname LIKE ? LIMIT 10',
            { '%' .. args[2] .. '%', '%' .. args[2] .. '%' }) or {}
        notify(src, 'Treffer: ' .. #rows)
        for _, r in ipairs(rows) do
            local warrants = MySQL.scalar.await('SELECT COUNT(*) FROM rp_warrants WHERE citizenid = ? AND active = 1', { r.citizenid }) or 0
            local fines = MySQL.scalar.await('SELECT COUNT(*) FROM rp_fines WHERE citizenid = ? AND paid_at IS NULL', { r.citizenid }) or 0
            notify(src, r.firstname .. ' ' .. r.lastname .. ' | ' .. r.job .. ' | Tel ' .. (r.phone or '-') .. ' | Haftbefehle: ' .. warrants .. ' | offene Bussgelder: ' .. fines)
            local notes = MySQL.query.await('SELECT note, created_at FROM rp_mdt_notes WHERE subject_citizenid = ? ORDER BY id DESC LIMIT ?',
                { r.citizenid, Config.MdtMaxNotes or 20 }) or {}
            for _, n in ipairs(notes) do notify(src, 'Notiz: ' .. n.note) end
        end
    elseif args[1] == 'fahrzeug' and args[2] then
        local ok, veh = pcall(function() return exports.eisenach_vehicles:FindByPlate(args[2]:upper()) end)
        if ok and veh then
            notify(src, veh.plate .. ' ' .. veh.model .. ' | Halter: ' .. (veh.firstname or '?') .. ' ' .. (veh.lastname or '') .. ' | Status: ' .. veh.state)
            local flags = MySQL.query.await('SELECT flag, reason FROM rp_vehicle_flags WHERE plate = ? AND active = 1', { veh.plate }) or {}
            for _, f in ipairs(flags) do notify(src, 'FAHNDUNG: ' .. f.flag .. ' - ' .. f.reason, 'warning') end
        else notify(src, 'Kennzeichen nicht gefunden.', 'error') end
    elseif args[1] == 'bericht' then
        table.remove(args, 1)
        local title = table.concat(args, ' ')
        if title == '' then notify(src, '/mdt bericht TITEL', 'error') return end
        MySQL.insert.await('INSERT INTO rp_mdt_reports (author_citizenid, title, body) VALUES (?, ?, ?)', { cid(src), title, title })
        notify(src, 'Bericht gespeichert.', 'success')
    elseif args[1] == 'fahndung' then
        local rows = MySQL.query.await('SELECT w.*, c.firstname, c.lastname FROM rp_warrants w LEFT JOIN rp_characters c ON c.citizenid = w.citizenid WHERE w.active = 1 LIMIT 15') or {}
        notify(src, 'Aktive Haftbefehle: ' .. #rows)
        for _, r in ipairs(rows) do notify(src, (r.firstname or '?') .. ' ' .. (r.lastname or '') .. ': ' .. r.reason) end
    elseif args[1] == 'notiz' and args[2] then
        local name = args[2]; table.remove(args, 1); table.remove(args, 1)
        local target = MySQL.single.await('SELECT * FROM rp_characters WHERE lastname LIKE ? OR firstname LIKE ? LIMIT 1',
            { '%' .. name .. '%', '%' .. name .. '%' })
        if not target then notify(src, 'Buerger nicht gefunden.', 'error') return end
        MySQL.insert.await('INSERT INTO rp_mdt_notes (subject_citizenid, author_citizenid, note) VALUES (?, ?, ?)',
            { target.citizenid, cid(src), table.concat(args, ' ') })
        notify(src, 'Notiz zur Akte ' .. target.firstname .. ' ' .. target.lastname .. ' gespeichert.', 'success')
    elseif args[1] == 'flag' and args[2] and args[3] then
        if job ~= 'police' then notify(src, 'Nur Polizei.', 'error') return end
        local plate = args[2]:upper(); local flag = args[3]
        table.remove(args, 1); table.remove(args, 1); table.remove(args, 1)
        if flag == 'loeschen' then
            MySQL.update.await('UPDATE rp_vehicle_flags SET active = 0, cleared_at = CURRENT_TIMESTAMP WHERE plate = ? AND active = 1', { plate })
            notify(src, 'Fahndungsflag fuer ' .. plate .. ' geloescht.', 'success')
        else
            MySQL.insert.await('INSERT INTO rp_vehicle_flags (plate, flag, reason, author_citizenid) VALUES (?, ?, ?, ?)',
                { plate, flag, table.concat(args, ' '), cid(src) })
            notify(src, 'Flag ' .. flag .. ' fuer ' .. plate .. ' gesetzt.', 'success')
        end
    elseif args[1] == 'berichte' then
        local rows = MySQL.query.await([[SELECT id, title, status, priority, plate, created_at
            FROM rp_mdt_reports ORDER BY priority, id DESC LIMIT 15]]) or {}
        notify(src, 'MDT-Berichte: ' .. #rows)
        for _, r in ipairs(rows) do
            notify(src, '#' .. r.id .. ' [P' .. r.priority .. '/' .. r.status .. '] ' .. r.title
                .. (r.plate and (' [' .. r.plate .. ']') or ''))
        end
    else
        TriggerEvent('eisenach_behoerden:mdtMenu', src)
    end
end, false)
RegisterCommand('haftbefehl', function(src, args)
    if jobOf(src) ~= 'police' and jobOf(src) ~= 'richter' then notify(src, 'Nur Polizei/Richter.', 'error') return end
    local target = tonumber(args[1]) or 0; table.remove(args, 1)
    local tc = cid(target); if not tc then notify(src, '/haftbefehl ID GRUND', 'error') return end
    MySQL.insert.await('INSERT INTO rp_warrants (citizenid, reason, issued_by) VALUES (?, ?, ?)',
        { tc, table.concat(args, ' '), cid(src) })
    notify(src, 'Haftbefehl ausgestellt.', 'success')
end, false)
-- Beweise / Gericht / Haft / Kaution
RegisterCommand('beweis', function(src, args)
    if jobOf(src) ~= 'police' then notify(src, 'Nur Polizei.', 'error') return end
    local label = table.concat(args, ' ')
    if label == '' then notify(src, '/beweis BESCHREIBUNG', 'error') return end
    local id = MySQL.insert.await('INSERT INTO rp_evidence (label, description, secured_by) VALUES (?, ?, ?)', { label, label, cid(src) })
    notify(src, 'Beweis #' .. id .. ' gesichert (Asservatenkammer).', 'success')
end, false)
RegisterCommand('asservaten', function(src)
    if jobOf(src) ~= 'police' and jobOf(src) ~= 'richter' then notify(src, 'Nur Polizei/Richter.', 'error') return end
    local rows = MySQL.query.await('SELECT * FROM rp_evidence ORDER BY id DESC LIMIT 10') or {}
    notify(src, 'Asservaten: ' .. #rows)
    for _, r in ipairs(rows) do notify(src, '#' .. r.id .. ' ' .. r.label) end
end, false)
RegisterCommand('anklage', function(src, args)
    if jobOf(src) ~= 'police' then notify(src, 'Nur Polizei.', 'error') return end
    local target = tonumber(args[1]) or 0; table.remove(args, 1)
    local tc = cid(target); if not tc then notify(src, '/anklage ID VORWURF', 'error') return end
    local id = MySQL.insert.await('INSERT INTO rp_court_cases (defendant_citizenid, charge, hearing_at) VALUES (?, ?, DATE_ADD(NOW(), INTERVAL 1 DAY))',
        { tc, table.concat(args, ' ') })
    notify(src, 'Gerichtsfall #' .. id .. ' angelegt, Termin morgen.', 'success')
    notify(target, 'Anklage erhoben. Gerichtstermin morgen am Amtsgericht Eisenach.', 'warning')
end, false)
RegisterCommand('urteil', function(src, args)
    if jobOf(src) ~= 'richter' then notify(src, 'Nur Richter.', 'error') return end
    local caseId = tonumber(args[1]) or 0; table.remove(args, 1)
    MySQL.update.await("UPDATE rp_court_cases SET verdict = ?, judge_citizenid = ?, status = 'geschlossen' WHERE id = ?",
        { table.concat(args, ' '), cid(src), caseId })
    notify(src, 'Urteil gespeichert.', 'success')
end, false)
RegisterCommand('haft', function(src, args)
    if jobOf(src) ~= 'police' then notify(src, 'Nur Polizei.', 'error') return end
    local target = tonumber(args[1]) or 0; local minutes = tonumber(args[2]) or 15; local bail = tonumber(args[3]) or 0
    local tc = cid(target); if not tc then notify(src, '/haft ID MINUTEN KAUTION', 'error') return end
    MySQL.insert.await('INSERT INTO rp_jail (citizenid, reason, minutes, bail) VALUES (?, ?, ?, ?)', { tc, 'Polizeihaft', minutes, bail })
    MySQL.update.await('UPDATE rp_warrants SET active = 0 WHERE citizenid = ?', { tc })
    TriggerClientEvent('eisenach_behoerden:waypoint', target, Config.Jail.x, Config.Jail.y)
    local ped = GetPlayerPed(target)
    if ped ~= 0 then SetEntityCoords(ped, Config.Jail.x, Config.Jail.y, Config.Jail.z, false, false, false, false) end
    notify(target, 'Haft: ' .. minutes .. ' Minuten. Kaution: ' .. euro(bail) .. ' (/kaution)', 'warning')
    notify(src, 'Inhaftiert.', 'success')
end, false)
RegisterCommand('kaution', function(src)
    local citizenid = cid(src); if not citizenid then return end
    local row = MySQL.single.await('SELECT * FROM rp_jail WHERE citizenid = ? AND released_at IS NULL ORDER BY id DESC LIMIT 1', { citizenid })
    if not row then notify(src, 'Du bist nicht in Haft.') return end
    if tonumber(row.bail) <= 0 then notify(src, 'Keine Kaution moeglich.', 'error') return end
    if removeMoney(citizenid, 'balance', tonumber(row.bail), 'Kaution') then
        MySQL.update.await('UPDATE rp_jail SET released_at = CURRENT_TIMESTAMP WHERE id = ?', { row.id })
        SetEntityCoords(GetPlayerPed(src), 441.0, -981.0, 30.7, false, false, false, false)
        notify(src, 'Kaution bezahlt, du bist frei.', 'success')
    else notify(src, 'Kaution: ' .. euro(row.bail), 'error') end
end, false)


-- MDT-Menue statt Chat-Befehle (Daten aus SQL)
local function mdtAllowed(src)
    local job = jobOf(src)
    return job == 'police' or job == 'ambulance' or job == 'feuerwehr'
end
AddEventHandler('eisenach_behoerden:mdtMenu', function(src)
    if not mdtAllowed(src) then notify(src, 'Nur Behoerden.', 'error') return end
    local reports = MySQL.query.await([[SELECT id, title, status, priority, plate, created_at
        FROM rp_mdt_reports ORDER BY priority, id DESC LIMIT 10]]) or {}
    local warrants = MySQL.query.await([[SELECT w.reason, c.firstname, c.lastname FROM rp_warrants w
        LEFT JOIN rp_characters c ON c.citizenid = w.citizenid WHERE w.active = 1 LIMIT 10]]) or {}
    local flags = MySQL.query.await([[SELECT plate, flag, reason FROM rp_vehicle_flags
        WHERE active = 1 ORDER BY id DESC LIMIT 10]]) or {}
    TriggerClientEvent('eisenach_behoerden:mdtMenu', src, reports, warrants, flags)
end)
RegisterNetEvent('eisenach_behoerden:mdtSearch', function(kind, query)
    local src = source
    if not mdtAllowed(src) or not query or query == '' then return end
    if kind == 'buerger' then
        local rows = MySQL.query.await([[SELECT c.*, (SELECT COUNT(*) FROM rp_warrants w
            WHERE w.citizenid = c.citizenid AND w.active = 1) AS warrants,
            (SELECT COUNT(*) FROM rp_fines f WHERE f.citizenid = c.citizenid AND f.paid_at IS NULL) AS fines
            FROM rp_characters c WHERE c.lastname LIKE ? OR c.firstname LIKE ? LIMIT 10]],
            { '%' .. query .. '%', '%' .. query .. '%' }) or {}
        for _, r in ipairs(rows) do
            r.notes = MySQL.query.await('SELECT note FROM rp_mdt_notes WHERE subject_citizenid = ? ORDER BY id DESC LIMIT ?',
                { r.citizenid, Config.MdtMaxNotes or 20 }) or {}
            r.vehicles = MySQL.query.await('SELECT plate, model, state FROM rp_player_vehicles WHERE citizenid = ? LIMIT 10',
                { r.citizenid }) or {}
        end
        TriggerClientEvent('eisenach_behoerden:mdtCitizens', src, rows)
    elseif kind == 'fahrzeug' then
        local ok, veh = pcall(function() return exports.eisenach_vehicles:FindByPlate(query:upper()) end)
        local flags = MySQL.query.await('SELECT flag, reason FROM rp_vehicle_flags WHERE plate = ? AND active = 1',
            { query:upper() }) or {}
        TriggerClientEvent('eisenach_behoerden:mdtVehicle', src, ok and veh or nil, flags)
    end
end)
RegisterNetEvent('eisenach_behoerden:mdtReport', function(title, body, priority, plate)
    local src = source
    if not mdtAllowed(src) or not title or title == '' then return end
    local id = MySQL.insert.await([[INSERT INTO rp_mdt_reports
        (author_citizenid, title, body, priority, plate) VALUES (?, ?, ?, ?, ?)]],
        { cid(src), tostring(title):sub(1, 191), tostring(body or title),
          math.max(1, math.min(3, tonumber(priority) or 2)),
          plate and plate ~= '' and tostring(plate):upper():sub(1, 16) or nil })
    notify(src, 'MDT-Bericht #' .. id .. ' gespeichert.', 'success')
end)
RegisterNetEvent('eisenach_behoerden:mdtReportStatus', function(reportId, status)
    local src = source
    if not mdtAllowed(src) then return end
    if status ~= 'offen' and status ~= 'in_bearbeitung' and status ~= 'geschlossen' then return end
    MySQL.update.await('UPDATE rp_mdt_reports SET status = ? WHERE id = ?', { status, tonumber(reportId) or 0 })
    notify(src, 'Bericht #' .. tostring(reportId) .. ': ' .. status, 'success')
end)
