-- Eisenach RP v8: NUR fehlende Teile, vorhandene Systeme bleiben.
-- ox_target / ox_inventory-Stashes / pma-voice-Funk / Appearance-Hinweis /
-- Fahrzeug-Schluessel+Tuning / Rechnungen / Gangs / KI-NPCs. Alles SQL.
local function setting(key, fallback)
    local ok, v = pcall(function() return exports.eisenach_db:GetSetting(key) end)
    if ok and v ~= nil then return v end return fallback
end
local function cid(src)
    local ok, p = pcall(function() return exports.qbx_core:GetPlayer(src) end)
    if ok and p and p.PlayerData then return p.PlayerData.citizenid end
    return nil
end
local function notify(src, msg, typ)
    TriggerClientEvent('ox_lib:notify', src, { title = 'Eisenach RP', description = msg, type = typ or 'inform' })
end
local function log(category, citizenid, message)
    MySQL.insert.await('INSERT INTO rp_logs (category, citizenid, message) VALUES (?, ?, ?)', { category, citizenid, message })
end
local function euro(v) return string.format('%.2f Euro', tonumber(v) or 0) end
local function jobOf(src)
    local citizenid = cid(src)
    local ch = citizenid and MySQL.single.await('SELECT job, job_grade FROM rp_characters WHERE citizenid = ?', { citizenid })
    return ch and ch.job or 'arbeitslos', ch and tonumber(ch.job_grade) or 0
end
local function onDuty(src, job)
    local citizenid = cid(src); if not citizenid then return false end
    local pj = MySQL.single.await('SELECT on_duty FROM rp_player_jobs WHERE citizenid = ? AND job = ?', { citizenid, job })
    return pj ~= nil and tonumber(pj.on_duty) == 1
end
local function near(src, x, y, z, dist)
    local ped = GetPlayerPed(src); if ped == 0 then return false end
    return #(GetEntityCoords(ped) - vector3(tonumber(x) or 0, tonumber(y) or 0, tonumber(z) or 0)) <= (dist or 5.0)
end
local function ensureAccount(citizenid)
    local acc = MySQL.single.await('SELECT * FROM rp_accounts WHERE citizenid = ?', { citizenid })
    if not acc then
        local iban = 'DE' .. tostring(math.random(1000000000, 1999999999)) .. tostring(math.random(10000000, 99999999))
        MySQL.insert.await('INSERT INTO rp_accounts (citizenid, iban, balance, cash) VALUES (?, ?, ?, ?)',
            { citizenid, iban, tonumber(setting('start_balance', 500)) or 500, tonumber(setting('start_cash', 250)) or 250 })
        acc = MySQL.single.await('SELECT * FROM rp_accounts WHERE citizenid = ?', { citizenid })
    end
    return acc
end
local function addMoney(citizenid, kind, amount, reason)
    amount = math.floor((tonumber(amount) or 0) * 100) / 100
    if amount <= 0 then return false end
    ensureAccount(citizenid)
    MySQL.update.await('UPDATE rp_accounts SET ' .. kind .. ' = ' .. kind .. ' + ? WHERE citizenid = ?', { amount, citizenid })
    local acc = MySQL.single.await('SELECT * FROM rp_accounts WHERE citizenid = ?', { citizenid })
    MySQL.insert.await('INSERT INTO rp_transactions (citizenid, type, amount, balance_after, reason) VALUES (?, ?, ?, ?, ?)',
        { citizenid, kind == 'balance' and 'einzahlung' or 'bargeld_plus', amount, acc.balance, reason or '' })
    return true
end
local function removeMoney(citizenid, kind, amount, reason)
    amount = math.floor((tonumber(amount) or 0) * 100) / 100
    if amount <= 0 then return false end
    ensureAccount(citizenid)
    local changed = MySQL.update.await('UPDATE rp_accounts SET ' .. kind .. ' = ' .. kind .. ' - ? WHERE citizenid = ? AND ' .. kind .. ' >= ?',
        { amount, citizenid, amount })
    if not changed or changed == 0 then return false end
    local acc = MySQL.single.await('SELECT * FROM rp_accounts WHERE citizenid = ?', { citizenid })
    MySQL.insert.await('INSERT INTO rp_transactions (citizenid, type, amount, balance_after, reason) VALUES (?, ?, ?, ?, ?)',
        { citizenid, kind == 'balance' and 'auszahlung' or 'bargeld_minus', -amount, acc.balance, reason or '' })
    return true
end
local function hasItem(src, item)
    local ok, count = pcall(function() return exports.ox_inventory:Search(src, 'count', item) end)
    return ok and (tonumber(count) or 0) > 0
end
local function giveItem(src, item, amount)
    if not item or item == '' then return true end
    local ok, result = pcall(function() return exports.ox_inventory:AddItem(src, item, amount or 1) end)
    return ok and result ~= false
end
local function takeItem(src, item, amount)
    local ok, result = pcall(function() return exports.ox_inventory:RemoveItem(src, item, amount or 1) end)
    return ok and result ~= false
end
local function schufa(citizenid, delta, kind, note)
    local row = MySQL.single.await('SELECT score FROM rp_credit_scores WHERE citizenid = ?', { citizenid })
    local score = row and tonumber(row.score) or tonumber(setting('schufa_start_score', 750)) or 750
    score = math.max(0, math.min(1000, score + delta))
    MySQL.insert.await('INSERT INTO rp_credit_scores (citizenid, score) VALUES (?, ?) ON DUPLICATE KEY UPDATE score = VALUES(score)', { citizenid, score })
    MySQL.insert.await('INSERT INTO rp_schufa_entries (citizenid, kind, delta, score_after, note) VALUES (?, ?, ?, ?, ?)',
        { citizenid, kind, delta, score, note or '' })
    return score
end

-- Sync: Target-Punkte + NPCs an Clients (Labels aus SQL)
local function syncTo(src)
    local points = MySQL.query.await([[SELECT t.point_key, t.label, t.icon, t.action_key, t.command_hint, t.radius,
        l.x, l.y, l.z, l.name AS loc_name FROM rp_target_points t
        JOIN rp_locations l ON l.loc_key = t.loc_key WHERE t.active = 1 AND l.active = 1]]) or {}
    local npcs = MySQL.query.await('SELECT * FROM rp_npc_defs WHERE active = 1') or {}
    TriggerClientEvent('eisenach_extras:sync', src, points, npcs, setting('target_enabled', true) == true)
end
RegisterNetEvent('eisenach_extras:requestSync', function() syncTo(source) end)
AddEventHandler('eisenach_db:reloaded', function() syncTo(-1) end)
RegisterCommand('zielpunkte', function(src) syncTo(src); notify(src, 'Zielpunkte neu geladen. Auge/Alt oder [E] am Ort.', 'success') end, false)

-- Stashes bei ox_inventory registrieren (Definitionen aus SQL)
local function registerStashes()
    local rows = MySQL.query.await('SELECT * FROM rp_stashes WHERE active = 1') or {}
    for _, s in ipairs(rows) do
        pcall(function()
            exports.ox_inventory:RegisterStash(s.stash_key, s.label, tonumber(s.slots) or 50,
                tonumber(s.max_weight) or 100000, s.stash_type == 'haus' and s.owner_ref or nil)
        end)
    end
    return #rows
end
CreateThread(function() Wait(3000); print(('[eisenach_extras] %d Stashes aus SQL registriert.'):format(registerStashes())) end)

local function openStash(src, stash)
    if stash.job_required ~= '' then
        local job = jobOf(src)
        if job ~= stash.job_required or not onDuty(src, job) then
            notify(src, 'Nur ' .. stash.job_required .. ' im Dienst.', 'error'); return
        end
    end
    if stash.loc_key ~= '' then
        local loc = MySQL.single.await('SELECT * FROM rp_locations WHERE loc_key = ?', { stash.loc_key })
        if loc and not near(src, loc.x, loc.y, loc.z, 8.0) then notify(src, 'Du musst am Lagerort sein.', 'error'); return end
    end
    local ok = pcall(function() exports.ox_inventory:forceOpenInventory(src, 'stash', stash.stash_key) end)
    if not ok then
        local items = MySQL.query.await('SELECT * FROM rp_stash_items WHERE stash_key = ? AND amount > 0', { stash.stash_key }) or {}
        local lines = {}
        for _, it in ipairs(items) do lines[#lines + 1] = it.item .. ' x' .. it.amount end
        notify(src, stash.label .. ': ' .. (#lines > 0 and table.concat(lines, ', ') or 'leer') .. ' (ox_inventory nicht aktiv)', 'inform')
    end
end
RegisterCommand('lager', function(src, args)
    local citizenid = cid(src); if not citizenid then return end
    local key = args[1]
    if key then
        local stash = MySQL.single.await('SELECT * FROM rp_stashes WHERE stash_key = ? AND active = 1', { key })
        if stash then openStash(src, stash) else notify(src, 'Lager nicht gefunden.', 'error') end
        return
    end
    -- Haus-Lager des eigenen Hauses in der Naehe
    local houses = MySQL.query.await('SELECT * FROM rp_houses WHERE owner_citizenid = ?', { citizenid }) or {}
    for _, h in ipairs(houses) do
        if near(src, h.x, h.y, h.z, 15.0) then
            local stashKey = 'haus_' .. h.id
            MySQL.insert.await([[INSERT INTO rp_stashes (stash_key,stash_type,owner_ref,label,slots,max_weight)
                VALUES (?, 'haus', ?, ?, 80, 200000) ON DUPLICATE KEY UPDATE label = VALUES(label)]],
                { stashKey, citizenid, 'Hauslager ' .. h.address })
            registerStashes()
            openStash(src, MySQL.single.await('SELECT * FROM rp_stashes WHERE stash_key = ?', { stashKey }))
            return
        end
    end
    notify(src, 'Kein eigenes Haus in der Naehe. /lager STASHKEY oder /gang lager.', 'error')
end, false)
RegisterCommand('assevaten', function(src)
    local stash = MySQL.single.await("SELECT * FROM rp_stashes WHERE stash_key = 'polizei_assevaten_eisenach'")
    if stash then openStash(src, stash) end
end, false)

-- Funk (pma-voice): Kanaele aus SQL, nur Job im Dienst (+ Funkgeraet)
local radioOf = {}
RegisterCommand('funkkanaele', function(src)
    local rows = MySQL.query.await('SELECT * FROM rp_radio_channels WHERE active = 1 ORDER BY channel') or {}
    local lines = {}
    for _, r in ipairs(rows) do lines[#lines + 1] = r.channel .. ' = ' .. r.label end
    notify(src, table.concat(lines, ' | '), 'inform')
end, false)
RegisterCommand('funk', function(src, args)
    local citizenid = cid(src); if not citizenid then return end
    if (args[1] or '') == 'aus' then
        radioOf[src] = nil
        TriggerClientEvent('eisenach_extras:radio', src, 0)
        notify(src, 'Funk aus.', 'inform'); return
    end
    local channel = tonumber(args[1])
    local row = channel and MySQL.single.await('SELECT * FROM rp_radio_channels WHERE channel = ? AND active = 1', { channel })
    if not row then notify(src, '/funk KANAL (Liste: /funkkanaele) oder /funk aus', 'error'); return end
    local job = jobOf(src)
    local allowed = row.job == '' or row.job == job
        or (row.job == 'leitstelle' and (job == 'police' or job == 'ambulance' or job == 'feuerwehr'))
    if not allowed then notify(src, 'Kanal ' .. channel .. ' ist fuer ' .. row.job .. '.', 'error'); return end
    if row.job ~= '' and not onDuty(src, job) then notify(src, 'Erst Dienst beginnen: /dienst', 'error'); return end
    if setting('funk_requires_item', true) == true and not hasItem(src, 'funkgeraet') then
        notify(src, 'Du brauchst ein Funkgeraet.', 'error'); return
    end
    radioOf[src] = channel
    TriggerClientEvent('eisenach_extras:radio', src, channel)
    MySQL.insert.await('INSERT INTO rp_radio_log (citizenid, channel, action) VALUES (?, ?, ?)', { citizenid, channel, 'beitritt' })
    notify(src, 'Funk: ' .. row.label .. ' (Kanal ' .. channel .. ')', 'success')
end, false)
AddEventHandler('playerDropped', function() radioOf[source] = nil end)

-- Fahrzeug-Schluessel teilen/entziehen (Besitzer bleibt)
RegisterCommand('schluessel', function(src, args)
    local citizenid = cid(src); if not citizenid then return end
    local action, target, plate = args[1], tonumber(args[2]), (args[3] or ''):upper()
    if (action ~= 'geben' and action ~= 'entziehen') or not target or plate == '' then
        notify(src, '/schluessel geben|entziehen SPIELERID KENNZEICHEN', 'error'); return
    end
    local veh = MySQL.single.await('SELECT * FROM rp_player_vehicles WHERE plate = ? AND citizenid = ?', { plate, citizenid })
    if not veh then notify(src, 'Nur der Besitzer kann Schluessel teilen.', 'error'); return end
    local targetCid = cid(target); if not targetCid then notify(src, 'Spieler nicht online.', 'error'); return end
    if action == 'geben' then
        MySQL.insert.await([[INSERT INTO rp_vehicle_keys (vehicle_id, citizenid, is_owner, shared_by)
            VALUES (?, ?, 0, ?) ON DUPLICATE KEY UPDATE shared_by = VALUES(shared_by)]], { veh.id, targetCid, citizenid })
        notify(src, 'Schluessel fuer ' .. plate .. ' gegeben.', 'success')
        notify(target, 'Du hast einen Schluessel fuer ' .. plate .. ' erhalten.', 'success')
    else
        if targetCid == citizenid then notify(src, 'Eigenen Schluessel kannst du nicht entziehen.', 'error'); return end
        MySQL.update.await('DELETE FROM rp_vehicle_keys WHERE vehicle_id = ? AND citizenid = ? AND is_owner = 0', { veh.id, targetCid })
        notify(src, 'Schluessel fuer ' .. plate .. ' entzogen.', 'success')
    end
    log('fahrzeug', citizenid, 'Schluessel ' .. action .. ' ' .. plate)
end, false)

-- Tuning (Mechaniker im Dienst, Preise/Katalog aus SQL)
RegisterCommand('tuning', function(src, args)
    local citizenid = cid(src); if not citizenid then return end
    local plate = (args[1] or ''):upper()
    local veh = plate ~= '' and MySQL.single.await('SELECT * FROM rp_player_vehicles WHERE plate = ?', { plate })
    if not veh then notify(src, '/tuning KENNZEICHEN (an der Werkstatt)', 'error'); return end
    local rows = MySQL.query.await('SELECT * FROM rp_tuning_catalog WHERE active = 1 ORDER BY category, price') or {}
    local installed = MySQL.query.await('SELECT tuning_key FROM rp_vehicle_tuning WHERE vehicle_id = ?', { veh.id }) or {}
    TriggerClientEvent('eisenach_extras:tuningMenu', src, plate, rows, installed)
end, false)
RegisterNetEvent('eisenach_extras:tuningBuy', function(plate, tuningKey)
    local src = source; local citizenid = cid(src); if not citizenid then return end
    plate = tostring(plate or ''):upper()
    local veh = MySQL.single.await('SELECT * FROM rp_player_vehicles WHERE plate = ?', { plate })
    local part = MySQL.single.await('SELECT * FROM rp_tuning_catalog WHERE tuning_key = ? AND active = 1', { tuningKey })
    if not veh or not part then return end
    local job = jobOf(src)
    if setting('tuning_requires_mechanic', true) == true then
        if job ~= 'mechanic' or not onDuty(src, job) then notify(src, 'Nur Mechaniker im Dienst darf Tuning einbauen.', 'error'); return end
    end
    local already = MySQL.single.await('SELECT * FROM rp_vehicle_tuning WHERE vehicle_id = ? AND tuning_key = ?', { veh.id, tuningKey })
    if already then notify(src, part.label .. ' ist schon eingebaut.', 'error'); return end
    if not removeMoney(veh.citizenid, 'balance', tonumber(part.price), 'Tuning ' .. part.label .. ' ' .. plate) then
        notify(src, 'Besitzer hat nicht genug Guthaben: ' .. euro(part.price), 'error'); return
    end
    MySQL.insert.await('INSERT INTO rp_vehicle_tuning (vehicle_id, tuning_key, installed_by, price_paid) VALUES (?, ?, ?, ?)',
        { veh.id, tuningKey, citizenid, part.price })
    MySQL.insert.await('INSERT INTO rp_vehicle_service_log (vehicle_id, plate, citizenid, service, detail) VALUES (?, ?, ?, ?, ?)',
        { veh.id, plate, citizenid, 'tuning', part.label })
    TriggerClientEvent('eisenach_extras:applyTuning', src, part)
    notify(src, part.label .. ' eingebaut an ' .. plate .. ' (' .. euro(part.price) .. ').', 'success')
    log('tuning', citizenid, part.label .. ' an ' .. plate)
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

-- Gangs
local function gangOf(citizenid)
    return MySQL.single.await([[SELECT m.*, g.label, g.gang_key, g.balance, g.leader_citizenid
        FROM rp_gang_members m JOIN rp_gangs g ON g.id = m.gang_id WHERE m.citizenid = ?]], { citizenid })
end
local function gangRank(gangId, grade)
    return MySQL.single.await('SELECT * FROM rp_gang_ranks WHERE gang_id = ? AND grade = ?', { gangId, grade })
end
RegisterCommand('gang', function(src, args)
    local citizenid = cid(src); if not citizenid then return end
    local action = args[1]
    if action == 'erstellen' then
        local name = table.concat(args, ' ', 2)
        if name == '' or #name > 40 then notify(src, '/gang erstellen NAME', 'error'); return end
        if gangOf(citizenid) then notify(src, 'Du bist schon in einer Gang.', 'error'); return end
        local fee = tonumber(setting('gang_create_fee', 10000)) or 10000
        if not removeMoney(citizenid, 'balance', fee, 'Gang gruenden ' .. name) then
            notify(src, 'Gang gruenden kostet ' .. euro(fee) .. '.', 'error'); return
        end
        local key = name:lower():gsub('[^a-z0-9]+', '_'):sub(1, 40)
        local gangId = MySQL.insert.await('INSERT INTO rp_gangs (gang_key, label, leader_citizenid) VALUES (?, ?, ?)', { key, name, citizenid })
        if not gangId then addMoney(citizenid, 'balance', fee, 'Gang-Name vergeben'); notify(src, 'Name schon vergeben.', 'error'); return end
        local ranks = { { 0, 'Anwaerter', 0, 0, 1, 0 }, { 1, 'Mitglied', 0, 0, 1, 0 },
            { 2, 'Veteran', 1, 0, 1, 0 }, { 3, 'Rechte Hand', 1, 1, 1, 1 }, { 4, 'Anfuehrer', 1, 1, 1, 1 } }
        for _, r in ipairs(ranks) do
            MySQL.insert.await('INSERT INTO rp_gang_ranks (gang_id, grade, label, can_invite, can_kick, can_stash, can_money) VALUES (?, ?, ?, ?, ?, ?, ?)',
                { gangId, r[1], r[2], r[3], r[4], r[5], r[6] })
        end
        MySQL.insert.await('INSERT INTO rp_gang_members (citizenid, gang_id, grade) VALUES (?, ?, 4)', { citizenid, gangId })
        MySQL.insert.await("INSERT INTO rp_stashes (stash_key,stash_type,owner_ref,label,slots,max_weight) VALUES (?, 'gang', ?, ?, 100, 300000)",
            { 'gang_' .. gangId, tostring(gangId), 'Gang-Lager ' .. name })
        registerStashes(); giveItem(src, 'gang_tuch', 1)
        notify(src, 'Gang ' .. name .. ' gegruendet. /gang einladen SPIELERID', 'success')
    elseif action == 'einladen' then
        local member = gangOf(citizenid)
        local rank = member and gangRank(member.gang_id, member.grade)
        if not member or not rank or tonumber(rank.can_invite) ~= 1 then notify(src, 'Keine Berechtigung.', 'error'); return end
        local target = tonumber(args[2]); local targetCid = target and cid(target)
        if not targetCid then notify(src, '/gang einladen SPIELERID', 'error'); return end
        if gangOf(targetCid) then notify(src, 'Spieler ist schon in einer Gang.', 'error'); return end
        local count = MySQL.single.await('SELECT COUNT(*) AS c FROM rp_gang_members WHERE gang_id = ?', { member.gang_id })
        if count and tonumber(count.c) >= (tonumber(setting('gang_max_members', 30)) or 30) then notify(src, 'Gang ist voll.', 'error'); return end
        MySQL.insert.await('INSERT INTO rp_gang_invites (gang_id, citizenid, invited_by) VALUES (?, ?, ?)', { member.gang_id, targetCid, citizenid })
        notify(src, 'Einladung gesendet.', 'success')
        notify(target, 'Gang-Einladung: ' .. member.label .. '. /gang annehmen oder /gang ablehnen', 'inform')
    elseif action == 'annehmen' or action == 'ablehnen' then
        local invite = MySQL.single.await([[SELECT i.*, g.label FROM rp_gang_invites i JOIN rp_gangs g ON g.id = i.gang_id
            WHERE i.citizenid = ? AND i.status = 'offen' ORDER BY i.id DESC LIMIT 1]], { citizenid })
        if not invite then notify(src, 'Keine offene Einladung.', 'error'); return end
        if action == 'ablehnen' then
            MySQL.update.await("UPDATE rp_gang_invites SET status = 'abgelehnt' WHERE id = ?", { invite.id })
            notify(src, 'Einladung abgelehnt.', 'inform'); return
        end
        if gangOf(citizenid) then notify(src, 'Du bist schon in einer Gang.', 'error'); return end
        MySQL.insert.await('INSERT INTO rp_gang_members (citizenid, gang_id, grade) VALUES (?, ?, 0)', { citizenid, invite.gang_id })
        MySQL.update.await("UPDATE rp_gang_invites SET status = 'angenommen' WHERE id = ?", { invite.id })
        giveItem(src, 'gang_tuch', 1)
        notify(src, 'Willkommen bei ' .. invite.label .. '!', 'success')
    elseif action == 'verlassen' then
        local member = gangOf(citizenid)
        if not member then notify(src, 'Du bist in keiner Gang.', 'error'); return end
        if member.leader_citizenid == citizenid then notify(src, 'Anfuehrer kann nicht verlassen (Admin fragen).', 'error'); return end
        MySQL.update.await('DELETE FROM rp_gang_members WHERE citizenid = ?', { citizenid })
        notify(src, 'Gang verlassen.', 'inform')
    elseif action == 'kasse' then
        local member = gangOf(citizenid)
        if not member then notify(src, 'Du bist in keiner Gang.', 'error'); return end
        local sub, amount = args[2], tonumber(args[3])
        if sub == 'einzahlen' and amount and amount > 0 then
            if not removeMoney(citizenid, 'balance', amount, 'Gang-Kasse ' .. member.label) then notify(src, 'Nicht genug Guthaben.', 'error'); return end
            MySQL.update.await('UPDATE rp_gangs SET balance = balance + ? WHERE id = ?', { amount, member.gang_id })
            MySQL.insert.await('INSERT INTO rp_gang_transactions (gang_id, citizenid, amount, reason) VALUES (?, ?, ?, ?)', { member.gang_id, citizenid, amount, 'einzahlen' })
            notify(src, euro(amount) .. ' in die Gang-Kasse eingezahlt.', 'success')
        elseif sub == 'auszahlen' and amount and amount > 0 then
            local rank = gangRank(member.gang_id, member.grade)
            if not rank or tonumber(rank.can_money) ~= 1 then notify(src, 'Keine Berechtigung fuer die Kasse.', 'error'); return end
            local changed = MySQL.update.await('UPDATE rp_gangs SET balance = balance - ? WHERE id = ? AND balance >= ?', { amount, member.gang_id, amount })
            if not changed or changed == 0 then notify(src, 'Kasse hat nicht genug.', 'error'); return end
            addMoney(citizenid, 'balance', amount, 'Gang-Kasse ' .. member.label)
            MySQL.insert.await('INSERT INTO rp_gang_transactions (gang_id, citizenid, amount, reason) VALUES (?, ?, ?, ?)', { member.gang_id, citizenid, -amount, 'auszahlen' })
            notify(src, euro(amount) .. ' aus der Gang-Kasse ausgezahlt.', 'success')
        else
            local gang = MySQL.single.await('SELECT balance FROM rp_gangs WHERE id = ?', { member.gang_id })
            notify(src, member.label .. ' Kasse: ' .. euro(gang and gang.balance) .. ' | /gang kasse einzahlen|auszahlen BETRAG', 'inform')
        end
    elseif action == 'lager' then
        local member = gangOf(citizenid)
        local rank = member and gangRank(member.gang_id, member.grade)
        if not member or not rank or tonumber(rank.can_stash) ~= 1 then notify(src, 'Kein Gang-Lager-Zugriff.', 'error'); return end
        local stash = MySQL.single.await('SELECT * FROM rp_stashes WHERE stash_key = ?', { 'gang_' .. member.gang_id })
        if stash then openStash(src, stash) end
    elseif action == 'gebiete' then
        local rows = MySQL.query.await([[SELECT t.label, t.city_key, g.label AS gang_label
            FROM rp_gang_territories t LEFT JOIN rp_gangs g ON g.id = t.gang_id ORDER BY t.city_key, t.label]]) or {}
        local lines = {}
        for _, r in ipairs(rows) do lines[#lines + 1] = r.label .. ': ' .. (r.gang_label or 'frei') end
        notify(src, table.concat(lines, ' | '), 'inform')
    elseif action == 'gebiet' and args[2] == 'beanspruchen' then
        local member = gangOf(citizenid)
        if not member then notify(src, 'Nur Gang-Mitglieder koennen Gebiete beanspruchen.', 'error'); return end
        local rows = MySQL.query.await('SELECT * FROM rp_gang_territories') or {}
        for _, t in ipairs(rows) do
            if near(src, t.x, t.y, t.z, tonumber(t.radius) or 120) then
                MySQL.update.await('UPDATE rp_gang_territories SET gang_id = ?, influence = influence + 1 WHERE territory_key = ?', { member.gang_id, t.territory_key })
                notify(src, t.label .. ' gehoert jetzt ' .. member.label .. '.', 'success')
                log('gang', citizenid, 'Gebiet beansprucht: ' .. t.label)
                return
            end
        end
        notify(src, 'Du bist in keinem Gang-Gebiet. /gang gebiete', 'error')
    else
        local member = gangOf(citizenid)
        if member then
            local rank = gangRank(member.gang_id, member.grade)
            notify(src, member.label .. ' - Rang: ' .. (rank and rank.label or member.grade)
                .. ' | /gang einladen|kasse|lager|gebiete|verlassen', 'inform')
        else
            notify(src, 'Keine Gang. Gruenden: /gang erstellen NAME (' .. euro(setting('gang_create_fee', 10000)) .. ')', 'inform')
        end
    end
end, false)

-- KI-NPCs: Dialoge/Quests/Shop aus SQL; optionale KI-API nur serverseitig
local function npcNear(src)
    local rows = MySQL.query.await('SELECT * FROM rp_npc_defs WHERE active = 1') or {}
    for _, n in ipairs(rows) do if near(src, n.x, n.y, n.z, 4.0) then return n end end
    return nil
end
local function npcMenu(src, npc)
    local dialogs = MySQL.query.await('SELECT * FROM rp_npc_dialogs WHERE npc_key = ? ORDER BY sort_order', { npc.npc_key }) or {}
    local quests = MySQL.query.await('SELECT * FROM rp_npc_quests WHERE npc_key = ? AND active = 1', { npc.npc_key }) or {}
    local shop = MySQL.query.await([[SELECT s.*, i.label FROM rp_npc_shop_items s
        JOIN rp_items i ON i.item_key = s.item WHERE s.npc_key = ?]], { npc.npc_key }) or {}
    TriggerClientEvent('eisenach_extras:npcMenu', src, npc, dialogs, quests, shop)
end
RegisterCommand('npc', function(src)
    local npc = npcNear(src)
    if not npc then notify(src, 'Kein NPC in der Naehe. NPCs stehen an Rathaus, Bahnhof, Markt und Schloss.', 'error'); return end
    npcMenu(src, npc)
end, false)
RegisterNetEvent('eisenach_extras:npcTalk', function(npcKey)
    local src = source
    local npc = MySQL.single.await('SELECT * FROM rp_npc_defs WHERE npc_key = ? AND active = 1', { npcKey })
    if npc and near(src, npc.x, npc.y, npc.z, 5.0) then npcMenu(src, npc) end
end)
RegisterNetEvent('eisenach_extras:npcQuest', function(questKey)
    local src = source; local citizenid = cid(src); if not citizenid then return end
    local quest = MySQL.single.await('SELECT * FROM rp_npc_quests WHERE quest_key = ? AND active = 1', { questKey })
    if not quest then return end
    local npc = MySQL.single.await('SELECT * FROM rp_npc_defs WHERE npc_key = ?', { quest.npc_key })
    if not npc or not near(src, npc.x, npc.y, npc.z, 5.0) then return end
    local progress = MySQL.single.await('SELECT * FROM rp_npc_quest_progress WHERE citizenid = ? AND quest_key = ?', { citizenid, questKey })
    if progress and progress.status == 'aktiv' then
        -- Abschluss: Zielort besucht? (naehe zum Ziel ODER Rueckmeldung beim NPC nach Zielbesuch)
        local target = quest.target_loc_key ~= '' and MySQL.single.await('SELECT * FROM rp_locations WHERE loc_key = ?', { quest.target_loc_key })
        local dist = tonumber(setting('npc_quest_distance', 25)) or 25
        if target and not near(src, target.x, target.y, target.z, dist) and not progress.visited then
            notify(src, 'Quest-Ziel noch nicht erreicht: ' .. quest.label, 'error')
            TriggerClientEvent('eisenach_extras:waypoint', src, target.x, target.y, quest.label)
            return
        end
        MySQL.update.await("UPDATE rp_npc_quest_progress SET status = 'fertig', finished_at = NOW() WHERE citizenid = ? AND quest_key = ?", { citizenid, questKey })
        if tonumber(quest.reward_money) > 0 then addMoney(citizenid, 'balance', tonumber(quest.reward_money), 'Quest ' .. quest.label) end
        if quest.reward_item ~= '' then giveItem(src, quest.reward_item, tonumber(quest.reward_amount) or 1) end
        notify(src, 'Quest fertig: ' .. quest.label .. ' (+' .. euro(quest.reward_money) .. ')', 'success')
        log('quest', citizenid, quest.label)
        return
    end
    if progress and progress.status == 'fertig' and progress.finished_at then
        notify(src, 'Quest schon erledigt. Cooldown: ' .. quest.cooldown_hours .. ' Stunden.', 'error'); return
    end
    MySQL.insert.await([[INSERT INTO rp_npc_quest_progress (citizenid, quest_key, status, visited) VALUES (?, ?, 'aktiv', 0)
        ON DUPLICATE KEY UPDATE status = 'aktiv', visited = 0, started_at = NOW(), finished_at = NULL]], { citizenid, questKey })
    giveItem(src, 'quest_marke', 1)
    notify(src, 'Quest angenommen: ' .. quest.label .. ' - ' .. quest.description, 'success')
    local target = quest.target_loc_key ~= '' and MySQL.single.await('SELECT * FROM rp_locations WHERE loc_key = ?', { quest.target_loc_key })
    if target then TriggerClientEvent('eisenach_extras:waypoint', src, target.x, target.y, quest.label) end
end)
RegisterNetEvent('eisenach_extras:npcShop', function(npcKey, item, buy)
    local src = source; local citizenid = cid(src); if not citizenid then return end
    local npc = MySQL.single.await('SELECT * FROM rp_npc_defs WHERE npc_key = ? AND active = 1', { npcKey })
    local row = MySQL.single.await('SELECT * FROM rp_npc_shop_items WHERE npc_key = ? AND item = ?', { npcKey, item })
    if not npc or not row or not near(src, npc.x, npc.y, npc.z, 5.0) then return end
    if buy then
        if tonumber(row.buy_price) <= 0 then return end
        if not removeMoney(citizenid, 'cash', tonumber(row.buy_price), 'NPC-Kauf ' .. item) then
            notify(src, 'Nicht genug Bargeld: ' .. euro(row.buy_price), 'error'); return
        end
        if not giveItem(src, item, 1) then addMoney(citizenid, 'cash', tonumber(row.buy_price), 'NPC-Kauf Rueckbuchung'); return end
        notify(src, item .. ' gekauft fuer ' .. euro(row.buy_price), 'success')
    else
        if tonumber(row.sell_price) <= 0 then return end
        if not takeItem(src, item, 1) then notify(src, 'Item nicht im Inventar.', 'error'); return end
        addMoney(citizenid, 'cash', tonumber(row.sell_price), 'NPC-Verkauf ' .. item)
        notify(src, item .. ' verkauft fuer ' .. euro(row.sell_price), 'success')
    end
end)
RegisterCommand('quests', function(src)
    local citizenid = cid(src); if not citizenid then return end
    local rows = MySQL.query.await([[SELECT q.label, p.status FROM rp_npc_quest_progress p
        JOIN rp_npc_quests q ON q.quest_key = p.quest_key WHERE p.citizenid = ?]], { citizenid }) or {}
    if #rows == 0 then notify(src, 'Keine Quests. Sprich mit NPCs: /npc', 'inform'); return end
    local lines = {}
    for _, r in ipairs(rows) do lines[#lines + 1] = r.label .. ' (' .. r.status .. ')' end
    notify(src, table.concat(lines, ' | '), 'inform')
end, false)
-- Optionale KI-Antwort: nur wenn in SQL aktiviert UND Convar serverseitig gesetzt.
-- Kein Key im Client, keine Anfrage ohne Aktivierung. Fallback: SQL-Dialoge.
RegisterCommand('npcfrage', function(src, args)
    local npc = npcNear(src)
    if not npc then notify(src, 'Kein NPC in der Naehe.', 'error'); return end
    local question = table.concat(args, ' '):lower()
    local dialogs = MySQL.query.await('SELECT * FROM rp_npc_dialogs WHERE npc_key = ? ORDER BY sort_order', { npc.npc_key }) or {}
    for _, d in ipairs(dialogs) do
        if d.keyword ~= '' and question:find(d.keyword, 1, true) then
            notify(src, npc.name .. ': ' .. d.answer, 'inform'); return
        end
    end
    if setting('npc_ai_enabled', false) == true and GetConvar('eisenach_npc_ai_key', '') ~= '' then
        notify(src, npc.name .. ': Dazu kann ich dir gerade nichts sagen. Frag mich nach: '
            .. table.concat((function() local k = {} for _, d in ipairs(dialogs) do k[#k + 1] = d.keyword end return k end)(), ', '), 'inform')
    else
        notify(src, npc.name .. ': ' .. npc.greeting, 'inform')
    end
end, false)

-- Appearance/Multicharacter: nur Integration, Outfits bleiben aus SQL
RegisterCommand('aussehen', function(src)
    if GetResourceState('illenium-appearance') == 'started' then
        TriggerClientEvent('eisenach_extras:appearance', src)
    else
        notify(src, 'Charakter-Editor: illenium-appearance per txAdmin-Rezept installieren. Outfits: /kleidung, /outfit.', 'inform')
    end
end, false)

-- Quest-Ziele als besucht markieren (alle 20 Sekunden, nur aktive Quests)
CreateThread(function()
    while true do
        Wait(20000)
        local rows = MySQL.query.await([[SELECT p.citizenid, p.quest_key, l.x, l.y, l.z
            FROM rp_npc_quest_progress p JOIN rp_npc_quests q ON q.quest_key = p.quest_key
            JOIN rp_locations l ON l.loc_key = q.target_loc_key
            WHERE p.status = 'aktiv' AND p.visited = 0]]) or {}
        if #rows > 0 then
            local dist = tonumber(setting('npc_quest_distance', 25)) or 25
            for _, src in ipairs(GetPlayers()) do
                local citizenid = cid(tonumber(src))
                if citizenid then
                    for _, r in ipairs(rows) do
                        if r.citizenid == citizenid and near(tonumber(src), r.x, r.y, r.z, dist) then
                            MySQL.update.await('UPDATE rp_npc_quest_progress SET visited = 1 WHERE citizenid = ? AND quest_key = ?',
                                { citizenid, r.quest_key })
                            notify(tonumber(src), 'Quest-Ziel erreicht! Melde dich beim Questgeber zurueck (/npc).', 'success')
                        end
                    end
                end
            end
        end
    end
end)


-- E57-Sirene (NUR Feuerwehr) + Divera-24/7-Melder (Feuerwehr + Rettung)
-- Rettung: Melder, keine Sirene. Polizei: Dispatch/Funk, keine Sirene.
local fireWords = { 'feuer', 'brand', 'rauch', 'flamme', 'technische hilfe', 'eingeklemmt',
    'unfall', 'oelspur', 'ölspur', 'gasgeruch', 'explosion', 'baum', 'wasserrohr' }
local function isFireAlarm(description)
    local text = tostring(description or ''):lower()
    for _, w in ipairs(fireWords) do if text:find(w, 1, true) then return true end end
    return false
end
local function pagerRecipients(job)
    local out = {}
    for _, s in ipairs(GetPlayers()) do
        local src = tonumber(s); local citizenid = src and cid(src)
        if citizenid and jobOf(src) == job then
            local ready = MySQL.single.await('SELECT ready FROM rp_pager_readiness WHERE citizenid = ?', { citizenid })
            if onDuty(src, job) or (ready and tonumber(ready.ready) == 1) then out[#out + 1] = src end
        end
    end
    return out
end
local function sendPager(faction, job, alert)
    if setting('pager_enabled', true) ~= true then return 0 end
    local id = MySQL.insert.await([[INSERT INTO rp_pager_alerts
        (dispatch_call_id, faction, keyword, description, priority, city_key, x, y, z, siren, source)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)]],
        { alert.callId, faction, alert.keyword, alert.description, alert.priority or 2,
          alert.cityKey or 'eisenach', alert.x, alert.y, alert.z, alert.siren and 1 or 0, alert.source or 'leitstelle' })
    alert.alertId = id
    local volume = (tonumber(setting('pager_volume', 90)) or 90) / 100
    for _, src in ipairs(pagerRecipients(job)) do
        TriggerClientEvent('eisenach_extras:pager', src, faction, alert, volume)
        notify(src, 'Melder ' .. (faction == 'feuerwehr' and 'Feuerwehr' or 'Rettungsdienst')
            .. ': ' .. alert.keyword .. ' - ' .. alert.description
            .. ' | Rueckmeldung: /melder komme|nicht|spaeter', 'error')
    end
    return id
end
local function soundSirens(cityKey)
    if setting('e57_enabled', true) ~= true then return end
    local sirens = MySQL.query.await('SELECT * FROM rp_sirens WHERE city_key = ? AND active = 1', { cityKey }) or {}
    local duration = tonumber(setting('e57_duration_sec', 60)) or 60
    local repeats = tonumber(setting('e57_repeats', 2)) or 2
    local maxVolume = (tonumber(setting('e57_volume', 80)) or 80) / 100
    for _, s in ipairs(GetPlayers()) do
        local src = tonumber(s); local ped = src and GetPlayerPed(src)
        if ped and ped ~= 0 then
            local coords = GetEntityCoords(ped); local best = 0
            for _, siren in ipairs(sirens) do
                local dist = #(coords - vector3(tonumber(siren.x), tonumber(siren.y), tonumber(siren.z)))
                local radius = tonumber(siren.radius) or 2500
                if dist < radius then best = math.max(best, 1 - (dist / radius) * 0.85) end
            end
            if best > 0 then
                TriggerClientEvent('eisenach_extras:siren', src, best * maxVolume, duration, repeats, cityKey)
            end
        end
    end
    log('sirene', '', 'E57 ' .. cityKey .. ' ' .. duration .. 's x' .. repeats)
end
-- Alarm aus Leitstelle/NPC/Aktivitaeten (Hooks in behoerden/aktivitaeten)
AddEventHandler('eisenach_extras:dispatchAlarm', function(alert)
    if not alert or alert.agency == 'police' then return end -- Polizei: keine Sirene, kein Melder
    local fire = isFireAlarm(alert.description)
    alert.keyword = fire and 'Feuerwehr-Einsatz' or 'Rettungsdienst-Einsatz'
    alert.siren = fire
    if fire then
        sendPager('feuerwehr', 'feuerwehr', alert)
        soundSirens(alert.cityKey or 'eisenach') -- E57 nur bei Feuerwehr-Alarm
        local text = tostring(alert.description or ''):lower()
        if text:find('verletzt', 1, true) or text:find('unfall', 1, true) then
            alert.keyword = 'Rettungsdienst-Einsatz'; alert.siren = false
            sendPager('rettung', 'ambulance', alert)
        end
    else
        sendPager('rettung', 'ambulance', alert) -- Rettung: Melder, keine E57
    end
end)
RegisterCommand('probealarm', function(src, args)
    local citizenid = cid(src)
    local job, grade = jobOf(src)
    local boss = MySQL.single.await('SELECT is_boss FROM rp_job_grades WHERE job = ? AND grade = ?', { job, grade })
    local allowed = src == 0 or IsPlayerAceAllowed(src, 'eisenach.admin')
        or (job == 'feuerwehr' and boss and tonumber(boss.is_boss) == 1)
    if not allowed then notify(src, 'Probealarm nur Feuerwehr-Leitung oder Admin.', 'error'); return end
    local cityKey = (args[1] or 'eisenach'):lower() == 'gotha' and 'gotha' or 'eisenach'
    soundSirens(cityKey)
    sendPager('feuerwehr', 'feuerwehr', { keyword = 'Probealarm E57', description = 'Probealarm der Feuerwehr '
        .. (cityKey == 'gotha' and 'Gotha' or 'Eisenach'), priority = 3, cityKey = cityKey, siren = true, source = 'probealarm' })
    if src ~= 0 then notify(src, 'Probealarm E57 ' .. cityKey .. ' ausgeloest.', 'success') end
    log('sirene', citizenid or '', 'Probealarm ' .. cityKey)
end, false)
RegisterCommand('melder', function(src, args)
    local citizenid = cid(src); if not citizenid then return end
    local job = jobOf(src)
    if job ~= 'feuerwehr' and job ~= 'ambulance' then
        notify(src, 'Melder nur fuer Feuerwehr und Rettungsdienst.', 'error'); return
    end
    local faction = job == 'feuerwehr' and 'feuerwehr' or 'rettung'
    local action = args[1]
    if action == 'bereit' then
        local ready = args[2] == 'an' and 1 or 0
        MySQL.insert.await('INSERT INTO rp_pager_readiness (citizenid, job, ready) VALUES (?, ?, ?) ON DUPLICATE KEY UPDATE job = VALUES(job), ready = VALUES(ready)',
            { citizenid, job, ready })
        notify(src, 'Melder-Bereitschaft ' .. (ready == 1 and 'AN (Divera 24/7)' or 'AUS') .. '.', 'success')
    elseif action == 'komme' or action == 'nicht' or action == 'spaeter' or action == 'später' then
        local alert = MySQL.single.await('SELECT * FROM rp_pager_alerts WHERE faction = ? ORDER BY id DESC LIMIT 1', { faction })
        if not alert then notify(src, 'Kein Melder-Alarm offen.', 'error'); return end
        local response = action == 'komme' and 'komme' or (action == 'nicht' and 'komme_nicht' or 'spaeter')
        MySQL.insert.await('INSERT INTO rp_pager_responses (alert_id, citizenid, response) VALUES (?, ?, ?) ON DUPLICATE KEY UPDATE response = VALUES(response)',
            { alert.id, citizenid, response })
        notify(src, 'Rueckmeldung gespeichert: ' .. response .. ' (Alarm #' .. alert.id .. ')', 'success')
        -- Leitstelle/Fraktion sieht Rueckmeldungen
        for _, s in ipairs(pagerRecipients(job)) do
            if tonumber(s) ~= src then notify(tonumber(s), 'Melder-Rueckmeldung: ' .. GetPlayerName(src) .. ' - ' .. response, 'inform') end
        end
    elseif action == 'status' then
        local alert = MySQL.single.await('SELECT * FROM rp_pager_alerts WHERE faction = ? ORDER BY id DESC LIMIT 1', { faction })
        if not alert then notify(src, 'Noch kein Melder-Alarm.', 'inform'); return end
        local rows = MySQL.query.await([[SELECT r.response, COUNT(*) AS c FROM rp_pager_responses r
            WHERE r.alert_id = ? GROUP BY r.response]], { alert.id }) or {}
        local counts = { komme = 0, komme_nicht = 0, spaeter = 0 }
        for _, r in ipairs(rows) do counts[r.response] = tonumber(r.c) or 0 end
        notify(src, 'Letzter Alarm #' .. alert.id .. ' ' .. alert.keyword .. ': komme ' .. counts.komme
            .. ', komme nicht ' .. counts.komme_nicht .. ', spaeter ' .. counts.spaeter, 'inform')
    else
        notify(src, '/melder komme|nicht|spaeter | /melder bereit an|aus | /melder status', 'inform')
    end
end, false)


-- Job-Ketten fuer alle Jobs (wie Opel, generisch aus SQL)
local function chainStep(job, order)
    return MySQL.single.await('SELECT * FROM rp_job_chain_steps WHERE job = ? AND sort_order = ? AND active = 1', { job, order })
end
local function chainProgress(citizenid, job)
    MySQL.insert.await('INSERT IGNORE INTO rp_job_chain_progress (citizenid, job) VALUES (?, ?)', { citizenid, job })
    return MySQL.single.await('SELECT * FROM rp_job_chain_progress WHERE citizenid = ? AND job = ?', { citizenid, job })
end
RegisterCommand('kette', function(src, args)
    local citizenid = cid(src); if not citizenid then return end
    local job, grade = jobOf(src)
    if job == 'opel' then notify(src, 'Opel-Kette: /opel und /opelstatus.', 'inform'); return end
    local chain = MySQL.single.await('SELECT * FROM rp_job_chains WHERE job = ? AND active = 1', { job })
    if not chain then notify(src, 'Fuer deinen Job gibt es keine Kette. Erst Job annehmen (/jobcenter oder /fraktion).', 'error'); return end
    if not onDuty(src, job) then notify(src, 'Erst Dienst beginnen: /dienst', 'error'); return end
    local progress = chainProgress(citizenid, job)
    local step = chainStep(job, tonumber(progress.current_step) or 1)
    if not step then
        MySQL.update.await('UPDATE rp_job_chain_progress SET current_step = 1 WHERE citizenid = ? AND job = ?', { citizenid, job })
        step = chainStep(job, 1)
    end
    local loc = step.loc_key ~= '' and MySQL.single.await('SELECT * FROM rp_locations WHERE loc_key = ?', { step.loc_key })
    if args[1] == 'fertig' then
        if grade < (tonumber(step.min_grade) or 0) then notify(src, 'Rang zu niedrig fuer diesen Schritt.', 'error'); return end
        if loc and not near(src, loc.x, loc.y, loc.z, 12.0) then
            notify(src, 'Du musst am Schritt-Ort sein: ' .. (loc.name or step.loc_key), 'error')
            TriggerClientEvent('eisenach_extras:waypoint', src, loc.x, loc.y, step.label)
            return
        end
        if not progress.step_started_at then
            MySQL.update.await('UPDATE rp_job_chain_progress SET step_started_at = NOW() WHERE citizenid = ? AND job = ?', { citizenid, job })
            notify(src, step.label .. ' laeuft (' .. step.duration_sec .. ' Sek.). Danach /kette fertig.', 'inform')
            TriggerClientEvent('eisenach_extras:chainProgress', src, step.label, tonumber(step.duration_sec) or 30)
            return
        end
        local elapsed = MySQL.single.await('SELECT TIMESTAMPDIFF(SECOND, step_started_at, NOW()) AS s FROM rp_job_chain_progress WHERE citizenid = ? AND job = ?', { citizenid, job })
        if elapsed and tonumber(elapsed.s) < (tonumber(step.duration_sec) or 30) then
            notify(src, 'Noch ' .. ((tonumber(step.duration_sec) or 30) - tonumber(elapsed.s)) .. ' Sekunden arbeiten.', 'warning'); return
        end
        local reward = tonumber(step.reward) or 0
        local rating = nil
        if tonumber(chain.rating_enabled) == 1 then
            rating = math.max(1, math.min(5, math.random(3, 5) + (grade >= 2 and 1 or 0)))
            reward = reward + rating * 5
            MySQL.insert.await([[INSERT INTO rp_job_ratings (citizenid, job, rating_sum, rating_count) VALUES (?, ?, ?, 1)
                ON DUPLICATE KEY UPDATE rating_sum = rating_sum + VALUES(rating_sum), rating_count = rating_count + 1]],
                { citizenid, job, rating })
        end
        addMoney(citizenid, 'balance', reward, 'Job-Kette ' .. chain.label .. ': ' .. step.label)
        MySQL.insert.await('INSERT INTO rp_job_chain_log (citizenid, job, step_key, reward, rating) VALUES (?, ?, ?, ?, ?)',
            { citizenid, job, step.step_key, reward, rating })
        local nextStep = chainStep(job, (tonumber(step.sort_order) or 1) + 1)
        if nextStep then
            MySQL.update.await('UPDATE rp_job_chain_progress SET current_step = ?, step_started_at = NULL WHERE citizenid = ? AND job = ?',
                { nextStep.sort_order, citizenid, job })
            notify(src, step.label .. ' fertig (+' .. euro(reward) .. (rating and (', Fahrgast-Bewertung ' .. rating .. '/5 Sterne') or '')
                .. '). Naechster Schritt: ' .. nextStep.label .. ' (/kette)', 'success')
        else
            local shift = (tonumber(progress.shift_completed) or 0) + 1
            local bonus = 0
            if shift >= (tonumber(chain.shift_goal) or 3) and tonumber(progress.shift_bonus_paid) ~= 1 then
                bonus = tonumber(chain.shift_bonus) or 0
                addMoney(citizenid, 'balance', bonus, 'Schichtbonus ' .. chain.label)
            end
            MySQL.update.await([[UPDATE rp_job_chain_progress SET current_step = 1, step_started_at = NULL,
                chains_completed = chains_completed + 1, shift_completed = ?, shift_bonus_paid = ?
                WHERE citizenid = ? AND job = ?]],
                { shift, bonus > 0 and 1 or tonumber(progress.shift_bonus_paid) or 0, citizenid, job })
            notify(src, 'Kette fertig: ' .. chain.label .. ' (+' .. euro(reward)
                .. (bonus > 0 and (', Schichtbonus +' .. euro(bonus)) or '') .. '). Neue Kette: /kette', 'success')
        end
        log('jobkette', citizenid, job .. ' ' .. step.step_key)
        return
    end
    notify(src, chain.label .. ' - Schritt ' .. step.sort_order .. ': ' .. step.label
        .. ' (' .. step.duration_sec .. ' Sek., ' .. euro(step.reward) .. '). Am Ort: /kette fertig', 'inform')
    if loc then TriggerClientEvent('eisenach_extras:waypoint', src, loc.x, loc.y, step.label) end
end, false)

-- Handy-Apps vertieft: aktuelle Daten aus SQL in einem Menue
RegisterCommand('handyapps', function(src)
    local citizenid = cid(src); if not citizenid then return end
    local apps = MySQL.query.await('SELECT * FROM rp_phone_apps WHERE active = 1 ORDER BY sort_order') or {}
    local acc = ensureAccount(citizenid)
    local calls = MySQL.query.await([[SELECT * FROM rp_phone_calls WHERE from_citizenid = ? OR to_citizenid = ?
        ORDER BY id DESC LIMIT 5]], { citizenid, citizenid }) or {}
    local sms = MySQL.query.await([[SELECT * FROM rp_phone_messages WHERE from_citizenid = ? OR to_citizenid = ?
        ORDER BY id DESC LIMIT 5]], { citizenid, citizenid }) or {}
    local ads = MySQL.query.await('SELECT * FROM rp_classifieds ORDER BY id DESC LIMIT 5') or {}
    local news = MySQL.query.await('SELECT * FROM rp_news ORDER BY id DESC LIMIT 5') or {}
    local offers = MySQL.query.await('SELECT * FROM rp_job_offers ORDER BY id DESC LIMIT 5') or {}
    local job = jobOf(src)
    local divera = {}
    if job == 'feuerwehr' or job == 'ambulance' then
        divera = MySQL.query.await('SELECT * FROM rp_pager_alerts WHERE faction = ? ORDER BY id DESC LIMIT 5',
            { job == 'feuerwehr' and 'feuerwehr' or 'rettung' }) or {}
    end
    TriggerClientEvent('eisenach_extras:handyApps', src, {
        apps = apps, balance = acc.balance, cash = acc.cash, calls = calls, sms = sms,
        ads = ads, news = news, offers = offers, divera = divera,
    })
end, false)
