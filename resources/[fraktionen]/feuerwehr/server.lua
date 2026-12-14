-- Eisenach RP v10 Struktur: eigener Ordner, alles SQL, 100%% Selfmade.
-- E57-Sirene nur Feuerwehr. Rettungsdienst: Melder, keine Sirene.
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
        TriggerClientEvent('feuerwehr:pager', src, faction, alert, volume)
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
                TriggerClientEvent('feuerwehr:siren', src, best * maxVolume, duration, repeats, cityKey)
            end
        end
    end
    log('sirene', '', 'E57 ' .. cityKey .. ' ' .. duration .. 's x' .. repeats)
end
-- Alarm aus Leitstelle/NPC/Aktivitaeten (Hooks in behoerden/aktivitaeten)
AddEventHandler('feuerwehr:dispatchAlarm', function(alert)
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


