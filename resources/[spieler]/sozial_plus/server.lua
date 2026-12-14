-- Eisenach RP v20 Sozial Plus: Freunde, Blockieren, Ruf, Status/Stimmung,
-- Geschenke nur Spielgeld. Alles SQL, serverseitig geprueft, 100% Selfmade.
local TITLE = 'Sozial Eisenach RP'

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
    local r = MySQL.single.await('SELECT firstname, lastname FROM rp_characters WHERE citizenid = ?', { c })
    if r then return ((r.firstname or '?') .. ' ' .. (r.lastname or '')):gsub('%s+$', '') end
    return c
end
local function onlineCid(src)
    src = tonumber(src)
    if not src or src <= 0 then return nil, nil end
    return cid(src), src
end
local function isBlocked(a, b)
    local r = MySQL.single.await(
        'SELECT id FROM rp_social_blocks WHERE citizenid = ? AND blocked_citizenid = ?', { a, b })
    return r ~= nil
end
local function near(src, target, maxDist)
    local a, b = GetPlayerPed(src), GetPlayerPed(target)
    if not a or a == 0 or not b or b == 0 then return false end
    local pa, pb = GetEntityCoords(a), GetEntityCoords(b)
    return #(pa - pb) <= (maxDist or 10.0)
end
local function reputation(c)
    local r = MySQL.single.await(
        'SELECT COALESCE(SUM(points),0) AS points, COUNT(*) AS total FROM rp_social_reputation WHERE to_citizenid = ?', { c })
    return tonumber(r and r.points) or 0, tonumber(r and r.total) or 0
end

local function showMenu(src)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    local friends = MySQL.scalar.await([[
        SELECT COUNT(*) FROM rp_social_friends
        WHERE status = 'accepted' AND (requester_citizenid = ? OR target_citizenid = ?)]], { c, c }) or 0
    local pending = MySQL.scalar.await(
        "SELECT COUNT(*) FROM rp_social_friends WHERE status = 'pending' AND target_citizenid = ?", { c }) or 0
    local st = MySQL.single.await('SELECT status_text FROM rp_social_status WHERE citizenid = ?', { c })
    local points = reputation(c)
    TriggerClientEvent('sozial_plus:menu', src, {
        friends = friends, pending = pending, reputation = points,
        status = st and st.status_text or 'kein Status',
    })
end

local function showFriends(src)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    local pendingRows = MySQL.query.await([[
        SELECT requester_citizenid AS citizenid FROM rp_social_friends
        WHERE status = 'pending' AND target_citizenid = ? ORDER BY created_at]], { c }) or {}
    local friendRows = MySQL.query.await([[
        SELECT CASE WHEN requester_citizenid = ? THEN target_citizenid ELSE requester_citizenid END AS citizenid
        FROM rp_social_friends
        WHERE status = 'accepted' AND (requester_citizenid = ? OR target_citizenid = ?)
        ORDER BY updated_at DESC]], { c, c, c }) or {}
    local online = {}
    for _, s in ipairs(GetPlayers()) do
        local oc = cid(tonumber(s))
        if oc then online[oc] = true end
    end
    for _, r in ipairs(pendingRows) do r.name = charName(r.citizenid) end
    for _, r in ipairs(friendRows) do
        r.name = charName(r.citizenid)
        r.online = online[r.citizenid] == true
        local st = MySQL.single.await('SELECT status_text FROM rp_social_status WHERE citizenid = ?', { r.citizenid })
        r.status_text = st and st.status_text or '-'
    end
    TriggerClientEvent('sozial_plus:friends', src, { pending = pendingRows, friends = friendRows })
end

RegisterCommand('sozial', function(src) showMenu(src) end, false)
RegisterCommand('freunde', function(src) showFriends(src) end, false)

RegisterCommand('freund', function(src, args)
    local c = cid(src)
    local tc, target = onlineCid(args[1])
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    if not tc then notify(src, 'Nutzung: /freund SPIELER_ID (Spieler muss online sein)', 'error') return end
    if tc == c then notify(src, 'Du kannst dich nicht selbst hinzufuegen.', 'error') return end
    if isBlocked(c, tc) or isBlocked(tc, c) then notify(src, 'Das geht nicht, einer von euch hat den anderen blockiert.', 'error') return end
    local existing = MySQL.single.await([[
        SELECT status FROM rp_social_friends
        WHERE (requester_citizenid = ? AND target_citizenid = ?)
           OR (requester_citizenid = ? AND target_citizenid = ?)]], { c, tc, tc, c })
    if existing then
        notify(src, existing.status == 'accepted' and 'Ihr seid schon Freunde.' or 'Anfrage laeuft schon.', 'error')
        return
    end
    local limit = math.max(1, math.floor(setting('social_friend_limit', 100)))
    local count = MySQL.scalar.await(
        "SELECT COUNT(*) FROM rp_social_friends WHERE status = 'accepted' AND (requester_citizenid = ? OR target_citizenid = ?)",
        { c, c }) or 0
    if count >= limit then notify(src, ('Freundeslimit erreicht (%d).'):format(limit), 'error') return end
    MySQL.insert.await(
        "INSERT INTO rp_social_friends (requester_citizenid, target_citizenid, status) VALUES (?, ?, 'pending')",
        { c, tc })
    notify(src, ('Freundschaftsanfrage an %s gesendet.'):format(charName(tc)), 'success')
    notify(target, ('%s moechte dein Freund sein. Annehmen: /freundannehmen %s'):format(charName(c), c))
end, false)

local function decideFriend(src, other, accept)
    local c = cid(src)
    if not c or not other or other == '' then
        notify(src, 'Nutzung: /freundannehmen CITIZENID oder /freundablehnen CITIZENID', 'error') return
    end
    if accept then
        local changed = MySQL.update.await([[
            UPDATE rp_social_friends SET status = 'accepted', updated_at = NOW()
            WHERE requester_citizenid = ? AND target_citizenid = ? AND status = 'pending']], { other, c })
        if not changed or changed == 0 then notify(src, 'Keine offene Anfrage von diesem Spieler.', 'error') return end
        notify(src, ('Du und %s seid jetzt Freunde.'):format(charName(other)), 'success')
    else
        local changed = MySQL.update.await([[
            DELETE FROM rp_social_friends
            WHERE requester_citizenid = ? AND target_citizenid = ? AND status = 'pending']], { other, c })
        if not changed or changed == 0 then notify(src, 'Keine offene Anfrage von diesem Spieler.', 'error') return end
        notify(src, 'Anfrage abgelehnt.', 'success')
    end
    showFriends(src)
end
RegisterCommand('freundannehmen', function(src, args) decideFriend(src, args[1], true) end, false)
RegisterCommand('freundablehnen', function(src, args) decideFriend(src, args[1], false) end, false)

RegisterCommand('freundentfernen', function(src, args)
    local c, other = cid(src), args[1]
    if not c or not other then notify(src, 'Nutzung: /freundentfernen CITIZENID', 'error') return end
    local changed = MySQL.update.await([[
        DELETE FROM rp_social_friends WHERE status = 'accepted'
        AND ((requester_citizenid = ? AND target_citizenid = ?)
          OR (requester_citizenid = ? AND target_citizenid = ?))]], { c, other, other, c })
    notify(src, changed and changed > 0 and 'Freund entfernt.' or 'Kein Freund mit dieser ID.',
        changed and changed > 0 and 'success' or 'error')
    showFriends(src)
end, false)

RegisterCommand('blockieren', function(src, args)
    local c = cid(src)
    local tc = onlineCid(args[1])
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    if not tc then notify(src, 'Nutzung: /blockieren SPIELER_ID', 'error') return end
    if tc == c then notify(src, 'Du kannst dich nicht selbst blockieren.', 'error') return end
    MySQL.insert.await('INSERT IGNORE INTO rp_social_blocks (citizenid, blocked_citizenid) VALUES (?, ?)', { c, tc })
    MySQL.update.await([[
        DELETE FROM rp_social_friends
        WHERE (requester_citizenid = ? AND target_citizenid = ?)
           OR (requester_citizenid = ? AND target_citizenid = ?)]], { c, tc, tc, c })
    notify(src, ('%s blockiert.'):format(charName(tc)), 'success')
end, false)

RegisterCommand('entblocken', function(src, args)
    local c, other = cid(src), args[1]
    if not c or not other then notify(src, 'Nutzung: /entblocken CITIZENID', 'error') return end
    local changed = MySQL.update.await(
        'DELETE FROM rp_social_blocks WHERE citizenid = ? AND blocked_citizenid = ?', { c, other })
    notify(src, changed and changed > 0 and 'Entsperrt.' or 'Nicht blockiert.',
        changed and changed > 0 and 'success' or 'error')
end, false)

RegisterCommand('blockliste', function(src)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    local rows = MySQL.query.await(
        'SELECT blocked_citizenid FROM rp_social_blocks WHERE citizenid = ? ORDER BY created_at', { c }) or {}
    for _, r in ipairs(rows) do r.name = charName(r.blocked_citizenid) end
    TriggerClientEvent('sozial_plus:blocks', src, rows)
end, false)

RegisterCommand('ruf', function(src, args)
    local c = cid(src)
    local tc, target = onlineCid(args[1])
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    if not tc then notify(src, 'Nutzung: /ruf SPIELER_ID GRUND', 'error') return end
    if tc == c then notify(src, 'Eigenen Ruf kannst du nicht erhoehen.', 'error') return end
    if isBlocked(c, tc) or isBlocked(tc, c) then notify(src, 'Das geht nicht, einer von euch hat den anderen blockiert.', 'error') return end
    if not near(src, target, setting('social_near_distance', 10)) then
        notify(src, 'Dafuer musst du in der Naehe des Spielers sein.', 'error') return
    end
    local reason = table.concat(args, ' ', 2)
    if reason == '' then reason = 'Gute Hilfe' end
    if #reason > 120 then reason = reason:sub(1, 120) end
    local inserted = MySQL.insert.await([[
        INSERT IGNORE INTO rp_social_reputation (from_citizenid, to_citizenid, points, reason, day_key)
        VALUES (?, ?, 1, ?, CURDATE())]], { c, tc, reason })
    if not inserted or inserted == 0 then
        notify(src, 'Diesen Spieler hast du heute schon bewertet.', 'error') return
    end
    notify(src, ('+1 Ruf fuer %s.'):format(charName(tc)), 'success')
    notify(target, ('%s hat dir +1 Ruf gegeben: %s'):format(charName(c), reason), 'success')
end, false)

RegisterCommand('meinruf', function(src)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    local points, total = reputation(c)
    local recent = MySQL.query.await([[
        SELECT from_citizenid, points, reason FROM rp_social_reputation
        WHERE to_citizenid = ? ORDER BY created_at DESC LIMIT 10]], { c }) or {}
    for _, r in ipairs(recent) do r.name = charName(r.from_citizenid) end
    TriggerClientEvent('sozial_plus:reputation', src, { points = points, total = total, recent = recent })
end, false)

RegisterCommand('status', function(src, args)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    local text = table.concat(args, ' ')
    if text == '' then
        local st = MySQL.single.await('SELECT status_text FROM rp_social_status WHERE citizenid = ?', { c })
        notify(src, 'Dein Status: ' .. (st and st.status_text or 'kein Status') .. ' | Setzen: /status TEXT')
        return
    end
    if #text > 80 then text = text:sub(1, 80) end
    MySQL.insert.await([[
        INSERT INTO rp_social_status (citizenid, status_text) VALUES (?, ?)
        ON DUPLICATE KEY UPDATE status_text = VALUES(status_text), updated_at = NOW()]], { c, text })
    notify(src, 'Status gesetzt: ' .. text, 'success')
end, false)

RegisterCommand('stimmung', function(src, args)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    if not args[1] then
        local rows = MySQL.query.await(
            'SELECT mood_key, label FROM rp_social_moods WHERE active = 1 ORDER BY sort_order') or {}
        TriggerClientEvent('sozial_plus:moods', src, rows)
        return
    end
    local mood = MySQL.single.await(
        'SELECT mood_key, label FROM rp_social_moods WHERE mood_key = ? AND active = 1', { args[1]:lower() })
    if not mood then notify(src, 'Unbekannte Stimmung. Liste: /stimmung', 'error') return end
    MySQL.insert.await([[
        INSERT INTO rp_social_status (citizenid, status_text, mood_key) VALUES (?, ?, ?)
        ON DUPLICATE KEY UPDATE status_text = VALUES(status_text), mood_key = VALUES(mood_key), updated_at = NOW()]],
        { c, mood.label, mood.mood_key })
    notify(src, 'Stimmung gesetzt: ' .. mood.label, 'success')
end, false)

RegisterCommand('geschenk', function(src, args)
    local c = cid(src)
    local tc, target = onlineCid(args[1])
    local amount = math.floor(tonumber(args[2]) or 0)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    if not tc or amount <= 0 then notify(src, 'Nutzung: /geschenk SPIELER_ID BETRAG (nur Spielgeld)', 'error') return end
    if tc == c then notify(src, 'Geschenk an dich selbst geht nicht.', 'error') return end
    if isBlocked(c, tc) or isBlocked(tc, c) then notify(src, 'Das geht nicht, einer von euch hat den anderen blockiert.', 'error') return end
    local maxGift = math.max(1, math.floor(setting('social_gift_max', 500)))
    if amount > maxGift then notify(src, ('Hoechstens %d Euro pro Geschenk.'):format(maxGift), 'error') return end
    if not near(src, target, setting('social_near_distance', 10)) then
        notify(src, 'Dafuer musst du in der Naehe des Spielers sein.', 'error') return
    end
    local okRemove, removed = pcall(function()
        return exports.core:RemoveMoney(c, 'cash', amount, 'Geschenk an ' .. charName(tc))
    end)
    if not okRemove or not removed then notify(src, 'Nicht genug Bargeld.', 'error') return end
    local okAdd, added = pcall(function()
        return exports.core:AddMoney(tc, 'cash', amount, 'Geschenk von ' .. charName(c))
    end)
    if not okAdd or not added then
        pcall(function() return exports.core:AddMoney(c, 'cash', amount, 'Geschenk Rueckbuchung') end)
        notify(src, 'Geschenk fehlgeschlagen, Geld zurueckgebucht.', 'error')
        return
    end
    MySQL.insert.await(
        'INSERT INTO rp_social_gifts (from_citizenid, to_citizenid, amount) VALUES (?, ?, ?)', { c, tc, amount })
    notify(src, ('%d Euro Spielgeld an %s verschenkt.'):format(amount, charName(tc)), 'success')
    notify(target, ('%s hat dir %d Euro Spielgeld geschenkt.'):format(charName(c), amount), 'success')
end, false)
