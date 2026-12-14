-- Spieldaten aus SQL (datenbank-Cache), Reload per /dbreload
CreateThread(function() while not exports.datenbank:IsReady() do Wait(100) end Config = exports.datenbank:GetConfig('jobcenter') end)
AddEventHandler('datenbank:reloaded', function() Config = exports.datenbank:GetConfig('jobcenter') end)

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
    if p and p.PlayerData.job then return p.PlayerData.job.name, (p.PlayerData.job.grade and p.PlayerData.job.grade.level) or 0 end
    local citizenid = cid(src)
    local ch = citizenid and MySQL.single.await('SELECT job, job_grade FROM rp_characters WHERE citizenid = ?', { citizenid })
    return ch and ch.job or 'arbeitslos', ch and ch.job_grade or 0
end
local function setJob(src, job, grade, actorCitizenid, historyAction)
    local citizenid = cid(src); if not citizenid then return false end
    local before = MySQL.single.await('SELECT job FROM rp_characters WHERE citizenid = ?', { citizenid })
    MySQL.update.await('UPDATE rp_characters SET job = ?, job_grade = ? WHERE citizenid = ?', { job, grade, citizenid })
    MySQL.insert.await('INSERT INTO rp_player_jobs (citizenid, job, grade) VALUES (?, ?, ?) ON DUPLICATE KEY UPDATE grade = VALUES(grade)', { citizenid, job, grade })
    if before and before.job ~= job then
        MySQL.update.await('UPDATE rp_player_jobs SET on_duty = 0 WHERE citizenid = ?', { citizenid })
        pcall(function() exports.qbx_core:SetJobDuty(src, false) end)
    end
    pcall(function() exports.qbx_core:SetJob(src, job, grade) end)
    if historyAction then
        local row = MySQL.single.await('SELECT join_type FROM rp_jobs WHERE name = ?', { job })
        if row and row.join_type == 'fraktion' then pcall(function()
            MySQL.insert.await('INSERT INTO rp_faction_history (citizenid, job, action, actor_citizenid, note) VALUES (?, ?, ?, ?, ?)',
                { citizenid, job, historyAction, actorCitizenid, 'Rangstufe ' .. tostring(grade) })
        end) end
    end
    return true
end
exports('SetJob', setJob)

-- ---------------------------------------------------------------------------
-- Fraktionen vs. Jobcenter (Daniels Vorschlag, alles per Datenbank):
-- Staatliche Fraktionen (Polizei, Rettungsdienst, Feuerwehr, Gericht,
-- Makler, Presse) nur per /fraktion: Bewerbung an die Leitung, Einladung
-- durch den Boss oder Admin. Normale Jobs direkt im Jobcenter.
-- Der Weg steht in rp_jobs.join_type ('fraktion' / 'jobcenter' / 'none').
-- ---------------------------------------------------------------------------
local function jobRow(job)
    return MySQL.single.await('SELECT * FROM rp_jobs WHERE name = ?', { job })
end
local function lowestGrade(job)
    local g = MySQL.single.await('SELECT MIN(grade) AS grade FROM rp_job_grades WHERE job = ?', { job })
    return g and tonumber(g.grade) or 0
end
local function characterName(citizenid)
    local ch = citizenid and MySQL.single.await('SELECT firstname, lastname FROM rp_characters WHERE citizenid = ?', { citizenid })
    if ch then return (ch.firstname or '') .. ' ' .. (ch.lastname or '') end
    return citizenid or '?'
end
local function factionHistory(citizenid, job, action, actorCitizenid, note)
    pcall(function()
        MySQL.insert.await('INSERT INTO rp_faction_history (citizenid, job, action, actor_citizenid, note) VALUES (?, ?, ?, ?, ?)',
            { citizenid, job, action, actorCitizenid, note or '' })
    end)
end
local function settingNumber(key, fallback)
    local ok, row = pcall(function()
        return MySQL.single.await('SELECT value FROM rp_settings WHERE setting_key = ?', { key })
    end)
    if ok and row then return tonumber(row.value) or fallback end
    return fallback
end
local function sourceByCitizenid(citizenid)
    for _, id in ipairs(GetPlayers()) do
        if cid(tonumber(id)) == citizenid then return tonumber(id) end
    end
    return nil
end
local function joinFactionByCitizenid(citizenid, job, action, actorCitizenid, note)
    local grade = lowestGrade(job)
    local target = sourceByCitizenid(citizenid)
    if target then
        setJob(target, job, grade)
    else
        MySQL.update.await('UPDATE rp_characters SET job = ?, job_grade = ? WHERE citizenid = ?', { job, grade, citizenid })
        MySQL.insert.await('INSERT INTO rp_player_jobs (citizenid, job, grade, on_duty) VALUES (?, ?, ?, 0) ON DUPLICATE KEY UPDATE grade = VALUES(grade), on_duty = 0',
            { citizenid, job, grade })
        MySQL.update.await('UPDATE rp_player_jobs SET on_duty = 0 WHERE citizenid = ?', { citizenid })
    end
    factionHistory(citizenid, job, action, actorCitizenid, note)
    log('fraktion', citizenid, action .. ': ' .. job)
    return grade
end

local function sendJobcenter(src)
    local citizenid = cid(src); if not citizenid then return end
    local currentJob, currentGrade = jobOf(src)
    local rows = MySQL.query.await([[SELECT j.name, j.label, j.description,
            MIN(g.salary_hour) AS salary_min, MAX(g.salary_hour) AS salary_max,
            t.label AS task_label, t.reward AS task_reward
        FROM rp_jobs j
        LEFT JOIN rp_job_grades g ON g.job = j.name
        LEFT JOIN rp_job_tasks t ON t.job = j.name AND t.active = 1
        WHERE j.join_type = 'jobcenter'
        GROUP BY j.name, j.label, j.description, j.sort_order, t.label, t.reward
        ORDER BY j.sort_order, j.label]]) or {}
    TriggerClientEvent('jobcenter:menu', src, {
        jobs = rows, currentJob = currentJob, currentGrade = currentGrade,
    })
end
RegisterCommand('jobcenter', sendJobcenter, false)
RegisterCommand('arbeitsagentur', sendJobcenter, false)
RegisterNetEvent('jobcenter:take', function(job)
    local src = source
    local citizenid = cid(src); if not citizenid then return end
    local row = jobRow(job)
    if not row or row.join_type ~= 'jobcenter' then
        notify(src, 'Dieser Job ist eine Fraktion. Beitritt nur per /fraktion (Bewerbung/Einladung), nicht im Jobcenter.', 'error')
        return
    end
    local currentJob = jobOf(src)
    if currentJob == job then notify(src, 'Diesen Job hast du schon.', 'warning') return end
    local current = jobRow(currentJob)
    if current and current.join_type == 'fraktion' then
        notify(src, 'Du bist in einer Fraktion (' .. current.label .. '). Erst mit /kuendigen austreten.', 'error')
        return
    end
    if not cooldown(src, 'jobcenter', 5) then notify(src, 'Kurz warten.', 'warning') return end
    setJob(src, job, lowestGrade(job))
    notify(src, 'Neuer Job: ' .. row.label .. '. Dienst am Arbeitsort mit /dienst starten.', 'success')
    log('job', citizenid, 'Jobcenter-Job angenommen: ' .. job)
end)
RegisterCommand('kuendigen', function(src)
    local citizenid = cid(src); local job = jobOf(src)
    local row = jobRow(job)
    setJob(src, 'arbeitslos', 0)
    if citizenid and row and row.join_type == 'fraktion' then
        factionHistory(citizenid, job, 'austritt', citizenid, 'Selbst gekuendigt')
    end
    notify(src, 'Gekuendigt. Du bist jetzt arbeitslos. Jobcenter: /jobcenter, Fraktionen: /fraktion')
end, false)
RegisterCommand('dienst', function(src)
    local citizenid = cid(src); local job, grade = jobOf(src)
    if not citizenid or job == 'arbeitslos' then notify(src, 'Du hast keinen Job. Jobcenter: /jobcenter, Fraktionen: /fraktion', 'error') return end
    local row = MySQL.single.await('SELECT * FROM rp_jobs WHERE name = ?', { job })
    local pj = MySQL.single.await('SELECT * FROM rp_player_jobs WHERE citizenid = ? AND job = ?', { citizenid, job })
    local onDuty = pj and pj.on_duty == 1
    if not onDuty and row and not near(src, row.duty_x, row.duty_y, row.duty_z, 25.0) then
        local atBranch = false
        for _, dp in ipairs(Config.DutyPoints or {}) do
            if dp.id == job and near(src, dp.x, dp.y, dp.z, 25.0) then atBranch = true end
        end
        if not atBranch then
            notify(src, 'Dienstbeginn nur am Arbeitsort/Aussenstelle: ' .. row.label .. ' (auch Gotha, /gotha)', 'error') return
        end
    end
    MySQL.insert.await('INSERT INTO rp_player_jobs (citizenid, job, grade, on_duty, duty_since) VALUES (?, ?, ?, ?, CURRENT_TIMESTAMP) ON DUPLICATE KEY UPDATE on_duty = VALUES(on_duty), duty_since = CURRENT_TIMESTAMP',
        { citizenid, job, grade, onDuty and 0 or 1 })
    pcall(function() exports.qbx_core:SetJobDuty(src, not onDuty) end)
    if not onDuty and job == 'opel' then
        MySQL.insert.await([[INSERT INTO rp_production_progress (citizenid, job, shift_started_at)
            VALUES (?, 'opel', CURRENT_TIMESTAMP)
            ON DUPLICATE KEY UPDATE shift_vehicles = 0, shift_earnings = 0,
            shift_bonus_paid = 0, shift_started_at = CURRENT_TIMESTAMP]], { citizenid })
    end
    notify(src, onDuty and 'Dienst beendet. Schoenen Feierabend!'
        or (job == 'opel' and 'Dienst begonnen. Produktionskette mit /opel.' or 'Dienst begonnen. Aufgabe mit /arbeit.'), 'success')
end, false)
RegisterCommand('arbeit', function(src)
    local citizenid = cid(src); local job, grade = jobOf(src)
    if job == 'opel' then TriggerEvent('opel:opelMenu', src) return end
    local task = Config.Tasks[job]
    if not citizenid or not task then notify(src, 'Keine Aufgabe fuer deinen Job.', 'error') return end
    local pj = MySQL.single.await('SELECT on_duty FROM rp_player_jobs WHERE citizenid = ? AND job = ?', { citizenid, job })
    if not pj or pj.on_duty ~= 1 then notify(src, 'Erst Dienst beginnen: /dienst', 'error') return end
    if not cooldown(src, 'arbeit', Config.TaskCooldownSec) then notify(src, 'Aufgabe laeuft noch / kurz warten.', 'warning') return end
    local bonus = 1 + grade * 0.10
    local reward = math.floor(task.reward * bonus)
    addMoney(citizenid, 'balance', reward, 'Aufgabe: ' .. task.label)
    pcall(function() exports.handy:AddSkillXp(citizenid, task.skill, 10) end)
    notify(src, task.label .. ' erledigt: +' .. euro(reward) .. ' aufs Konto.', 'success')
end, false)
RegisterCommand('jobhilfe', function(src)
    local job, grade = jobOf(src)
    local g = MySQL.single.await('SELECT label, salary_hour FROM rp_job_grades WHERE job = ? AND grade = ?', { job, grade })
    notify(src, ('Job: %s | Rang: %s | Gehalt: %s/Std. | /dienst /arbeit /kuendigen /jobcenter /fraktion' .. (job == 'opel' and ' /opel /schichtziel' or '')):format(job, g and g.label or '-', g and euro(g.salary_hour) or '-'))
end, false)
-- Gehalt alle 15 Minuten anteilig, nur im Dienst (SQL)
CreateThread(function()
    while true do
        Wait((Config.SalaryTickMinutes or 15) * 60000)
        local rows = MySQL.query.await([[SELECT pj.citizenid, pj.job, pj.grade, g.salary_hour FROM rp_player_jobs pj
            JOIN rp_job_grades g ON g.job = pj.job AND g.grade = pj.grade WHERE pj.on_duty = 1]]) or {}
        for _, r in ipairs(rows) do
            local pay = math.floor(tonumber(r.salary_hour) * Config.SalaryTickMinutes / 60 * 100) / 100
            addMoney(r.citizenid, 'balance', pay, 'Gehalt ' .. r.job)
            MySQL.update.await('UPDATE rp_player_jobs SET total_minutes = total_minutes + ? WHERE citizenid = ? AND job = ?',
                { Config.SalaryTickMinutes, r.citizenid, r.job })
        end
    end
end)
-- Boss: einstellen/entlassen/Rang (nur Leitungs-Rang, SQL)
local function isBoss(src)
    local job, grade = jobOf(src)
    local g = MySQL.single.await('SELECT is_boss FROM rp_job_grades WHERE job = ? AND grade = ?', { job, grade })
    return g and g.is_boss == 1, job
end
RegisterCommand('bossmenu', function(src)
    local boss, job = isBoss(src)
    if not boss then notify(src, 'Nur fuer die Leitung.', 'error') return end
    local rows = MySQL.query.await('SELECT citizenid, firstname, lastname, job_grade FROM rp_characters WHERE job = ?', { job }) or {}
    notify(src, 'Mitarbeiter (' .. job .. '): ' .. #rows .. '. /entlassen ID, /rang ID STUFE, Fraktion: /fraktion (Bewerbungen/Einladungen), Jobcenter-Job: /einstellen ID')
    for _, r in ipairs(rows) do notify(src, r.firstname .. ' ' .. r.lastname .. ' - Rang ' .. r.job_grade) end
end, false)
RegisterCommand('einstellen', function(src, args)
    local boss, job = isBoss(src); local target = tonumber(args[1]) or 0
    if not boss or not cid(target) then notify(src, 'Nur Leitung / Ziel ungueltig.', 'error') return end
    local row = jobRow(job)
    if row and row.join_type == 'fraktion' then
        notify(src, 'Fraktion: nicht direkt einstellen. Mit /fraktion einladen ' .. target .. ' einladen oder Bewerbung annehmen.', 'warning')
        return
    end
    setJob(target, job, lowestGrade(job)); notify(src, 'Eingestellt.', 'success'); notify(target, 'Du wurdest eingestellt: ' .. job, 'success')
end, false)
RegisterCommand('entlassen', function(src, args)
    local boss, job = isBoss(src); local target = tonumber(args[1]) or 0
    local tjob = jobOf(target)
    if not boss or tjob ~= job then notify(src, 'Nur eigene Mitarbeiter.', 'error') return end
    local row = jobRow(job)
    setJob(target, 'arbeitslos', 0)
    if row and row.join_type == 'fraktion' then
        factionHistory(cid(target), job, 'entlassung', cid(src), 'Durch Leitung entlassen')
    end
    notify(src, 'Entlassen.', 'success'); notify(target, 'Du wurdest entlassen: ' .. job, 'warning')
end, false)
RegisterCommand('rang', function(src, args)
    local boss, job = isBoss(src); local target = tonumber(args[1]) or 0; local grade = tonumber(args[2]) or 0
    local exists = MySQL.single.await('SELECT * FROM rp_job_grades WHERE job = ? AND grade = ?', { job, grade })
    if not boss or not exists or jobOf(target) ~= job then notify(src, 'Ungueltig.', 'error') return end
    setJob(target, job, grade); notify(src, 'Rang gesetzt.', 'success'); notify(target, 'Neuer Rang: ' .. exists.label, 'success')
end, false)

-- Fraktionen: Bewerbung, Einladung, Leitung entscheidet (alles SQL)
local function expireInvites()
    pcall(function()
        MySQL.update.await("UPDATE rp_faction_invites SET status = 'abgelaufen', decided_at = CURRENT_TIMESTAMP WHERE status = 'offen' AND expires_at < CURRENT_TIMESTAMP")
    end)
end
local function sendFraktionMenu(src)
    local citizenid = cid(src); if not citizenid then return end
    expireInvites()
    local currentJob, currentGrade = jobOf(src)
    local boss, bossJob = isBoss(src)
    local bossRow = boss and jobRow(bossJob) or nil
    local isFactionBoss = boss and bossRow and bossRow.join_type == 'fraktion'
    local factions = MySQL.query.await([[SELECT j.name, j.label, j.description,
            MIN(g.salary_hour) AS salary_min, MAX(g.salary_hour) AS salary_max,
            (SELECT COUNT(*) FROM rp_characters c WHERE c.job = j.name) AS members
        FROM rp_jobs j LEFT JOIN rp_job_grades g ON g.job = j.name
        WHERE j.join_type = 'fraktion'
        GROUP BY j.name, j.label, j.description, j.sort_order
        ORDER BY j.sort_order, j.label]]) or {}
    local applications = MySQL.query.await([[SELECT a.id, a.job, a.status, a.message, a.created_at, j.label
        FROM rp_faction_applications a JOIN rp_jobs j ON j.name = a.job
        WHERE a.citizenid = ? ORDER BY a.id DESC LIMIT 10]], { citizenid }) or {}
    local invites = MySQL.query.await([[SELECT i.id, i.job, i.inviter_name, i.expires_at, j.label
        FROM rp_faction_invites i JOIN rp_jobs j ON j.name = i.job
        WHERE i.citizenid = ? AND i.status = 'offen' AND i.expires_at >= CURRENT_TIMESTAMP
        ORDER BY i.id DESC]], { citizenid }) or {}
    local pending = {}
    if isFactionBoss then
        pending = MySQL.query.await([[SELECT id, citizenid, applicant_name, message, created_at
            FROM rp_faction_applications WHERE job = ? AND status = 'offen'
            ORDER BY id ASC LIMIT 25]], { bossJob }) or {}
    end
    local history = MySQL.query.await([[SELECT h.job, h.action, h.note, h.created_at, j.label
        FROM rp_faction_history h LEFT JOIN rp_jobs j ON j.name = h.job
        WHERE h.citizenid = ? ORDER BY h.id DESC LIMIT 10]], { citizenid }) or {}
    TriggerClientEvent('jobcenter:fraktionMenu', src, {
        factions = factions, applications = applications, invites = invites,
        pending = pending, history = history, currentJob = currentJob,
        currentGrade = currentGrade, boss = isFactionBoss, bossJob = isFactionBoss and bossJob or nil,
        minChars = settingNumber('fraktion_bewerbung_min_zeichen', 20),
        maxChars = settingNumber('fraktion_bewerbung_max_zeichen', 1000),
    })
end

local function applyFaction(src, job, message)
    local citizenid = cid(src); if not citizenid then return end
    local row = jobRow(job)
    if not row or row.join_type ~= 'fraktion' then
        notify(src, 'Das ist keine Fraktion. Normale Jobs gibt es im Jobcenter: /jobcenter', 'error') return
    end
    if jobOf(src) == job then notify(src, 'Du bist schon in dieser Fraktion.', 'warning') return end
    message = tostring(message or ''):gsub('^%s+', ''):gsub('%s+$', '')
    local minChars = settingNumber('fraktion_bewerbung_min_zeichen', 20)
    local maxChars = settingNumber('fraktion_bewerbung_max_zeichen', 1000)
    if #message < minChars then
        notify(src, 'Bewerbung zu kurz: mindestens ' .. minChars .. ' Zeichen. Warum willst du in die Fraktion?', 'error') return
    end
    if #message > maxChars then message = message:sub(1, maxChars) end
    local cooldownMin = settingNumber('fraktion_bewerbung_cooldown_minuten', 5)
    if not cooldown(src, 'fraktion_bewerbung', cooldownMin * 60) then
        notify(src, 'Bitte kurz warten, bevor du dich erneut bewirbst.', 'warning') return
    end
    local pending = MySQL.single.await("SELECT id FROM rp_faction_applications WHERE citizenid = ? AND job = ? AND status = 'offen'", { citizenid, job })
    if pending then notify(src, 'Du hast schon eine offene Bewerbung bei ' .. row.label .. '.', 'warning') return end
    local ok = pcall(function()
        MySQL.insert.await('INSERT INTO rp_faction_applications (citizenid, job, applicant_name, message) VALUES (?, ?, ?, ?)',
            { citizenid, job, characterName(citizenid), message })
    end)
    if not ok then notify(src, 'Bewerbung konnte nicht gespeichert werden (evtl. schon offen).', 'error') return end
    factionHistory(citizenid, job, 'bewerbung', citizenid, message:sub(1, 200))
    notify(src, 'Bewerbung an ' .. row.label .. ' gesendet. Die Leitung entscheidet, Stand mit /fraktion.', 'success')
    -- Leitung online informieren
    for _, id in ipairs(GetPlayers()) do
        local pid = tonumber(id)
        if pid ~= src and jobOf(pid) == job then
            local b = isBoss(pid)
            if b then notify(pid, 'Neue Fraktions-Bewerbung: ' .. characterName(citizenid) .. ' - ansehen mit /fraktion', 'inform') end
        end
    end
end
RegisterNetEvent('jobcenter:fraktionApply', function(job, message) applyFaction(source, job, message) end)

RegisterNetEvent('jobcenter:fraktionWithdraw', function(applicationId)
    local src = source; local citizenid = cid(src); if not citizenid then return end
    local changed = MySQL.update.await("UPDATE rp_faction_applications SET status = 'zurueckgezogen', decided_by = ?, decided_at = CURRENT_TIMESTAMP WHERE id = ? AND citizenid = ? AND status = 'offen'",
        { citizenid, tonumber(applicationId) or 0, citizenid })
    if changed and changed > 0 then notify(src, 'Bewerbung zurueckgezogen.', 'success')
    else notify(src, 'Keine offene Bewerbung mit dieser Nummer.', 'error') end
end)

local function decideApplication(src, applicationId, accept)
    local boss, bossJob = isBoss(src)
    local bossRow = boss and jobRow(bossJob) or nil
    if not boss or not bossRow or bossRow.join_type ~= 'fraktion' then
        notify(src, 'Nur die Fraktionsleitung entscheidet ueber Bewerbungen.', 'error') return
    end
    local app = MySQL.single.await('SELECT * FROM rp_faction_applications WHERE id = ?', { tonumber(applicationId) or 0 })
    if not app or app.job ~= bossJob or app.status ~= 'offen' then
        notify(src, 'Bewerbung nicht gefunden oder schon entschieden.', 'error') return
    end
    local changed = MySQL.update.await("UPDATE rp_faction_applications SET status = ?, decided_by = ?, decided_at = CURRENT_TIMESTAMP WHERE id = ? AND status = 'offen'",
        { accept and 'angenommen' or 'abgelehnt', cid(src), app.id })
    if not changed or changed == 0 then notify(src, 'Schon entschieden.', 'warning') return end
    if accept then
        joinFactionByCitizenid(app.citizenid, app.job, 'bewerbung_angenommen', cid(src), 'Bewerbung #' .. app.id)
        notify(src, characterName(app.citizenid) .. ' aufgenommen in ' .. bossRow.label .. ' (niedrigster Rang).', 'success')
        local target = sourceByCitizenid(app.citizenid)
        if target then notify(target, 'Bewerbung angenommen: Willkommen bei ' .. bossRow.label .. '! Dienst mit /dienst.', 'success') end
    else
        factionHistory(app.citizenid, app.job, 'bewerbung_abgelehnt', cid(src), 'Bewerbung #' .. app.id)
        notify(src, 'Bewerbung von ' .. characterName(app.citizenid) .. ' abgelehnt.', 'inform')
        local target = sourceByCitizenid(app.citizenid)
        if target then notify(target, 'Deine Bewerbung bei ' .. bossRow.label .. ' wurde abgelehnt.', 'warning') end
    end
end
RegisterNetEvent('jobcenter:fraktionDecide', function(applicationId, accept)
    decideApplication(source, applicationId, accept == true)
end)

local function inviteToFaction(src, target)
    local boss, bossJob = isBoss(src)
    local bossRow = boss and jobRow(bossJob) or nil
    if not boss or not bossRow or bossRow.join_type ~= 'fraktion' then
        notify(src, 'Nur die Fraktionsleitung kann einladen.', 'error') return
    end
    target = tonumber(target) or 0
    local targetCid = cid(target)
    if not targetCid or target == src then notify(src, 'Ziel ungueltig: /fraktion einladen SPIELER-ID', 'error') return end
    if jobOf(target) == bossJob then notify(src, 'Spieler ist schon in deiner Fraktion.', 'warning') return end
    expireInvites()
    local pending = MySQL.single.await("SELECT id FROM rp_faction_invites WHERE citizenid = ? AND job = ? AND status = 'offen'", { targetCid, bossJob })
    if pending then notify(src, 'Spieler hat schon eine offene Einladung.', 'warning') return end
    local hours = settingNumber('fraktion_einladung_stunden', 72)
    local ok = pcall(function()
        MySQL.insert.await('INSERT INTO rp_faction_invites (citizenid, job, invited_by, inviter_name, expires_at) VALUES (?, ?, ?, ?, DATE_ADD(CURRENT_TIMESTAMP, INTERVAL ? HOUR))',
            { targetCid, bossJob, cid(src), characterName(cid(src)), hours })
    end)
    if not ok then notify(src, 'Einladung konnte nicht gespeichert werden.', 'error') return end
    factionHistory(targetCid, bossJob, 'einladung', cid(src), 'Gueltig ' .. hours .. ' Stunden')
    notify(src, characterName(targetCid) .. ' in ' .. bossRow.label .. ' eingeladen.', 'success')
    notify(target, 'Einladung: ' .. bossRow.label .. ' moechte dich aufnehmen. Annehmen mit /fraktion.', 'success')
end
RegisterNetEvent('jobcenter:fraktionInvite', function(target) inviteToFaction(source, target) end)

local function decideInvite(src, inviteId, accept)
    local citizenid = cid(src); if not citizenid then return end
    expireInvites()
    local invite = MySQL.single.await('SELECT * FROM rp_faction_invites WHERE id = ?', { tonumber(inviteId) or 0 })
    if not invite or invite.citizenid ~= citizenid or invite.status ~= 'offen' then
        notify(src, 'Einladung nicht gefunden, abgelaufen oder schon entschieden.', 'error') return
    end
    local changed = MySQL.update.await("UPDATE rp_faction_invites SET status = ?, decided_at = CURRENT_TIMESTAMP WHERE id = ? AND status = 'offen'",
        { accept and 'angenommen' or 'abgelehnt', invite.id })
    if not changed or changed == 0 then notify(src, 'Schon entschieden.', 'warning') return end
    local row = jobRow(invite.job)
    if accept then
        joinFactionByCitizenid(citizenid, invite.job, 'einladung_angenommen', invite.invited_by, 'Einladung #' .. invite.id)
        notify(src, 'Willkommen bei ' .. (row and row.label or invite.job) .. '! Dienst mit /dienst.', 'success')
    else
        factionHistory(citizenid, invite.job, 'einladung_abgelehnt', citizenid, 'Einladung #' .. invite.id)
        notify(src, 'Einladung abgelehnt.', 'inform')
    end
end
RegisterNetEvent('jobcenter:fraktionInviteDecide', function(inviteId, accept)
    decideInvite(source, inviteId, accept == true)
end)

RegisterCommand('fraktion', function(src, args)
    local sub = args[1] and args[1]:lower() or nil
    if not sub then sendFraktionMenu(src) return end
    if sub == 'bewerben' then
        local job = args[2]
        table.remove(args, 1); table.remove(args, 1)
        if not job then notify(src, '/fraktion bewerben police|ambulance|feuerwehr|richter|makler|presse TEXT', 'error') return end
        applyFaction(src, job:lower(), table.concat(args, ' '))
    elseif sub == 'einladen' then
        inviteToFaction(src, tonumber(args[2]) or 0)
    elseif sub == 'annehmen' then
        decideApplication(src, tonumber(args[2]) or 0, true)
    elseif sub == 'ablehnen' then
        decideApplication(src, tonumber(args[2]) or 0, false)
    elseif sub == 'einladung' then
        local what = args[2] and args[2]:lower() or ''
        decideInvite(src, tonumber(args[3]) or 0, what == 'annehmen')
    elseif sub == 'bewerbungen' then
        local boss, bossJob = isBoss(src)
        if not boss then notify(src, 'Nur Leitung.', 'error') return end
        local rows = MySQL.query.await("SELECT id, applicant_name, message FROM rp_faction_applications WHERE job = ? AND status = 'offen' ORDER BY id", { bossJob }) or {}
        notify(src, 'Offene Bewerbungen (' .. bossJob .. '): ' .. #rows .. ' - /fraktion annehmen|ablehnen NUMMER')
        for _, r in ipairs(rows) do notify(src, '#' .. r.id .. ' ' .. r.applicant_name .. ': ' .. r.message) end
    else
        notify(src, '/fraktion = Menue | bewerben JOB TEXT | einladen ID (Leitung) | annehmen|ablehnen NUMMER (Leitung) | einladung annehmen|ablehnen NUMMER')
    end
end, false)
RegisterCommand('fraktionen', function(src) sendFraktionMenu(src) end, false)

