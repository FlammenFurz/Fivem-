-- Eisenach RP v10 Struktur: eigener Ordner, alles SQL, 100%% Selfmade.
local function setting(key, fallback)
    local ok, v = pcall(function() return exports.datenbank:GetSetting(key) end)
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

