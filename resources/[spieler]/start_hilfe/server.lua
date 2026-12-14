-- Eisenach RP v18 Start & Hilfe: Tutorial, Hilfe-Center, Einstellungen,
-- Feedback/Bugmelden, Spielzeit- und Tagesbonus. Alles SQL, serverseitig
-- geprueft, Belohnungen nur Spielgeld und nur einmal, 100% Selfmade.
local TITLE = 'Start & Hilfe Eisenach RP'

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
local function credit(c, amount, reason)
    amount = math.floor(tonumber(amount) or 0)
    if not c or amount <= 0 then return false end
    local changed = MySQL.update.await('UPDATE rp_accounts SET balance = balance + ? WHERE citizenid = ?', { amount, c })
    if not changed or changed == 0 then return false end
    local bal = MySQL.scalar.await('SELECT balance FROM rp_accounts WHERE citizenid = ?', { c }) or 0
    MySQL.insert.await(
        'INSERT INTO rp_transactions (citizenid, type, amount, balance_after, reason) VALUES (?, ?, ?, ?, ?)',
        { c, 'einnahme', amount, bal, reason or TITLE })
    return true
end

-- Tutorial: Schritte der Reihe nach, Belohnung nur einmal (SQL-Progress)
local function tutorialData(c)
    local steps = MySQL.query.await(
        'SELECT step_key, title, description, command_hint, reward, sort_order FROM rp_tutorial_steps WHERE active = 1 ORDER BY sort_order') or {}
    local done = {}
    if c then
        local rows = MySQL.query.await('SELECT step_key FROM rp_tutorial_progress WHERE citizenid = ?', { c }) or {}
        for _, r in ipairs(rows) do done[r.step_key] = true end
    end
    local doneCount, nextKey = 0, nil
    for _, s in ipairs(steps) do
        s.done = done[s.step_key] == true
        if s.done then doneCount = doneCount + 1 elseif not nextKey then nextKey = s.step_key end
    end
    return steps, doneCount, nextKey
end

local function showTutorial(src)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    local steps, doneCount, nextKey = tutorialData(c)
    TriggerClientEvent('start_hilfe:tutorial', src, { steps = steps, doneCount = doneCount, nextKey = nextKey })
end

RegisterCommand('tutorial', function(src, args)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    if (args[1] or ''):lower() == 'fertig' then
        local key = args[2]
        if not key then notify(src, '/tutorial fertig STEP_KEY', 'error') return end
        local steps, _, nextKey = tutorialData(c)
        if key ~= nextKey then
            notify(src, nextKey and ('Erst den naechsten Schritt machen: ' .. nextKey) or 'Tutorial schon komplett fertig.', 'error')
            return
        end
        local step
        for _, s in ipairs(steps) do if s.step_key == key then step = s end end
        local inserted = MySQL.insert.await(
            'INSERT IGNORE INTO rp_tutorial_progress (citizenid, step_key) VALUES (?, ?)', { c, key })
        if not inserted or inserted == 0 then notify(src, 'Schritt schon erledigt.', 'error') return end
        if step and credit(c, step.reward, 'Tutorial: ' .. step.title) then
            notify(src, ('Schritt fertig: %s (+%d Euro Spielgeld aufs Konto)'):format(step.title, step.reward), 'success')
        else
            notify(src, 'Schritt fertig: ' .. (step and step.title or key), 'success')
        end
        showTutorial(src)
        return
    end
    showTutorial(src)
end, false)
RegisterCommand('ersteschritte', function(src) showTutorial(src) end, false)

-- Hilfe-Center: Artikel aus SQL, Suche per Text
RegisterCommand('hilfecenter', function(src, args)
    local q = table.concat(args, ' ')
    local rows
    if q ~= '' then
        local like = '%' .. q .. '%'
        rows = MySQL.query.await(
            [[SELECT article_key, category, title, body, command_hint FROM rp_help_articles
              WHERE active = 1 AND (title LIKE ? OR body LIKE ? OR category LIKE ?)
              ORDER BY sort_order LIMIT 30]], { like, like, like }) or {}
    else
        rows = MySQL.query.await(
            'SELECT article_key, category, title, body, command_hint FROM rp_help_articles WHERE active = 1 ORDER BY sort_order LIMIT 40') or {}
    end
    if src == 0 then
        for _, r in ipairs(rows) do print(('[%s] %s: %s (%s)'):format(r.category, r.title, r.body, r.command_hint or '')) end
        return
    end
    TriggerClientEvent('start_hilfe:help', src, rows)
end, false)

-- Spieler-Einstellungen: nur erlaubte Schluessel/Werte aus SQL-Definitionen
RegisterCommand('einstellungen', function(src, args)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    local key, value = args[1], args[2]
    if key and value then
        local def = MySQL.single.await(
            'SELECT setting_key, label, allowed_values FROM rp_player_setting_defs WHERE setting_key = ? AND active = 1', { key })
        if not def then notify(src, 'Unbekannte Einstellung. /einstellungen zeigt alle.', 'error') return end
        local allowed = false
        for v in (def.allowed_values or ''):gmatch('[^,]+') do if v == value then allowed = true end end
        if not allowed then
            notify(src, ('Erlaubt fuer %s: %s'):format(def.label, def.allowed_values), 'error')
            return
        end
        MySQL.insert.await(
            [[INSERT INTO rp_player_settings (citizenid, setting_key, value) VALUES (?, ?, ?)
              ON DUPLICATE KEY UPDATE value = VALUES(value)]], { c, key, value })
        notify(src, ('%s ist jetzt: %s'):format(def.label, value), 'success')
        TriggerClientEvent('start_hilfe:settingsChanged', src, key, value)
        return
    end
    local defs = MySQL.query.await(
        'SELECT setting_key, label, default_value, allowed_values FROM rp_player_setting_defs WHERE active = 1 ORDER BY sort_order') or {}
    local mine = {}
    local rows = MySQL.query.await('SELECT setting_key, value FROM rp_player_settings WHERE citizenid = ?', { c }) or {}
    for _, r in ipairs(rows) do mine[r.setting_key] = r.value end
    for _, d in ipairs(defs) do d.value = mine[d.setting_key] or d.default_value end
    TriggerClientEvent('start_hilfe:settings', src, defs)
end, false)

-- Feedback und Bugmelden: Rate-Limit aus SQL, Team sieht Liste
local function addFeedback(src, category, args)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    local msg = table.concat(args, ' ')
    if #msg < 5 then notify(src, 'Bitte kurz beschreiben (mind. 5 Zeichen).', 'error') return end
    if #msg > 500 then msg = msg:sub(1, 500) end
    local limit = math.max(1, math.floor(setting('feedback_per_hour', 3)))
    local recent = tonumber(MySQL.scalar.await(
        'SELECT COUNT(*) FROM rp_feedback WHERE citizenid = ? AND created_at > DATE_SUB(NOW(), INTERVAL 1 HOUR)', { c })) or 0
    if recent >= limit then notify(src, 'Bitte spaeter wieder melden (Limit pro Stunde).', 'error') return end
    local id = MySQL.insert.await(
        'INSERT INTO rp_feedback (citizenid, category, message) VALUES (?, ?, ?)', { c, category, msg })
    notify(src, ('Danke! Meldung #%s ist beim Team.'):format(tostring(id or '?')), 'success')
end
RegisterCommand('feedback', function(src, args) addFeedback(src, 'feedback', args) end, false)
RegisterCommand('bugmelden', function(src, args) addFeedback(src, 'bug', args) end, false)
RegisterCommand('feedbackliste', function(src)
    if src ~= 0 and not IsPlayerAceAllowed(src, 'eisenach.support') then notify(src, 'Nur Team.', 'error') return end
    local rows = MySQL.query.await(
        [[SELECT id, citizenid, category, message, status, created_at FROM rp_feedback
          WHERE status = 'offen' ORDER BY created_at LIMIT 20]]) or {}
    if #rows == 0 then notify(src, 'Keine offenen Meldungen.', 'success') return end
    for _, r in ipairs(rows) do
        notify(src, ('#%s [%s] %s: %s'):format(r.id, r.category, r.citizenid, r.message))
    end
end, false)
RegisterCommand('feedbackfertig', function(src, args)
    if src ~= 0 and not IsPlayerAceAllowed(src, 'eisenach.admin') then notify(src, 'Nur Admin+.', 'error') return end
    local id = tonumber(args[1])
    if not id then notify(src, '/feedbackfertig ID', 'error') return end
    local changed = MySQL.update.await(
        "UPDATE rp_feedback SET status = 'fertig', handled_by = ?, handled_at = NOW() WHERE id = ? AND status = 'offen'",
        { cid(src) or 'console', id })
    notify(src, changed and changed > 0 and ('Meldung #%d erledigt.'):format(id) or 'Meldung nicht gefunden oder schon fertig.',
        changed and changed > 0 and 'success' or 'error')
end, false)

-- Spielzeit: jede Minute serverseitig zaehlen (rp_players), Meilensteine einmal
CreateThread(function()
    while true do
        Wait(60000)
        for _, src in ipairs(GetPlayers()) do
            local license = GetPlayerIdentifierByType(src, 'license')
            if license then
                MySQL.insert.await('INSERT IGNORE INTO rp_players (license, name) VALUES (?, ?)',
                    { license, GetPlayerName(src) or '' })
                MySQL.update.await(
                    'UPDATE rp_players SET playtime_minutes = playtime_minutes + 1, last_seen = NOW() WHERE license = ?',
                    { license })
            end
        end
    end
end)

local function playtimeMinutes(src)
    local license = GetPlayerIdentifierByType(src, 'license')
    if not license then return 0 end
    return tonumber(MySQL.scalar.await(
        'SELECT playtime_minutes FROM rp_players WHERE license = ?', { license })) or 0
end

RegisterCommand('spielzeit', function(src, args)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    local minutes = playtimeMinutes(src)
    local rewards = MySQL.query.await(
        'SELECT reward_key, label, minutes_required, reward FROM rp_playtime_rewards WHERE active = 1 ORDER BY minutes_required') or {}
    local claimed = {}
    local rows = MySQL.query.await('SELECT reward_key FROM rp_playtime_claims WHERE citizenid = ?', { c }) or {}
    for _, r in ipairs(rows) do claimed[r.reward_key] = true end
    if (args[1] or ''):lower() == 'abholen' then
        local got = 0
        for _, r in ipairs(rewards) do
            if minutes >= r.minutes_required and not claimed[r.reward_key] then
                local inserted = MySQL.insert.await(
                    'INSERT IGNORE INTO rp_playtime_claims (citizenid, reward_key) VALUES (?, ?)', { c, r.reward_key })
                if inserted and inserted > 0 and credit(c, r.reward, 'Spielzeit: ' .. r.label) then
                    got = got + r.reward
                end
            end
        end
        notify(src, got > 0 and ('Spielzeit-Bonus abgeholt: +%d Euro Spielgeld.'):format(got)
            or 'Noch kein neuer Spielzeit-Bonus bereit.', got > 0 and 'success' or 'inform')
        return
    end
    for _, r in ipairs(rewards) do
        r.claimed = claimed[r.reward_key] == true
        r.ready = minutes >= r.minutes_required and not r.claimed
    end
    TriggerClientEvent('start_hilfe:playtime', src, { minutes = minutes, rewards = rewards })
end, false)

-- Tagesbonus: einmal pro Tag, Streak aus SQL, nur Spielgeld
RegisterCommand('tagesbonus', function(src)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    local row = MySQL.single.await(
        'SELECT last_claim, streak, DATEDIFF(CURDATE(), last_claim) AS diff FROM rp_daily_bonus WHERE citizenid = ?', { c })
    if row and tonumber(row.diff) == 0 then
        notify(src, ('Tagesbonus heute schon abgeholt. Streak: %d Tage. Morgen wieder!'):format(row.streak or 1), 'inform')
        return
    end
    local streak = 1
    if row and tonumber(row.diff) == 1 then streak = math.min((row.streak or 1) + 1, 30) end
    local base = math.max(0, math.floor(setting('daily_bonus_base', 100)))
    local perDay = math.max(0, math.floor(setting('daily_bonus_per_streak_day', 10)))
    local cap = math.max(base, math.floor(setting('daily_bonus_cap', 300)))
    local amount = math.min(cap, base + (streak - 1) * perDay)
    MySQL.insert.await(
        [[INSERT INTO rp_daily_bonus (citizenid, last_claim, streak, total_claims) VALUES (?, CURDATE(), ?, 1)
          ON DUPLICATE KEY UPDATE last_claim = CURDATE(), streak = VALUES(streak), total_claims = total_claims + 1]],
        { c, streak })
    if credit(c, amount, 'Tagesbonus Tag ' .. streak) then
        notify(src, ('Tagesbonus: +%d Euro Spielgeld (Streak %d Tage).'):format(amount, streak), 'success')
    else
        notify(src, 'Konto nicht gefunden, Bonus konnte nicht gebucht werden.', 'error')
    end
end, false)

-- Startmenue: alles an einem Ort (dunkel/orange im Client)
RegisterCommand('startmenu', function(src)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    local _, doneCount, nextKey = tutorialData(c)
    local total = tonumber(MySQL.scalar.await(
        'SELECT COUNT(*) FROM rp_tutorial_steps WHERE active = 1')) or 0
    TriggerClientEvent('start_hilfe:start', src, {
        tutorialDone = doneCount, tutorialTotal = total, nextKey = nextKey,
        minutes = playtimeMinutes(src),
    })
end, false)

exports('GetTutorialProgress', function(c)
    if not c then return nil end
    local _, doneCount, nextKey = tutorialData(c)
    return { done = doneCount, nextKey = nextKey }
end)
