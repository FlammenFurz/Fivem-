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


-- Makler: freie Haeuser + offene Kaufanfragen aus SQL (Verkauf laeuft in haeuser).
RegisterCommand('makler', function(src)
    local citizenid = cid(src); if not citizenid then return end
    local job = jobOf(src)
    if job ~= 'makler' and job ~= 'immobilien' then
        notify(src, 'Nur fuer Immobilien/Makler. Bewerbung per /fraktion.', 'error'); return
    end
    local free = MySQL.scalar.await('SELECT COUNT(*) FROM rp_houses WHERE owner_citizenid IS NULL') or 0
    local total = MySQL.scalar.await('SELECT COUNT(*) FROM rp_houses') or 0
    local req = MySQL.scalar.await("SELECT COUNT(*) FROM rp_house_requests WHERE status = 'offen'") or 0
    notify(src, ('Immobilien Eisenach: %d von %d Haeusern frei, %d offene Kaufanfragen. Liste /haeuserliste, Genehmigen /hausgenehmigen.')
        :format(tonumber(free) or 0, tonumber(total) or 0, tonumber(req) or 0), 'success')
end, false)
