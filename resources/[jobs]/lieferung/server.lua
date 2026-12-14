-- Eisenach RP v10 Struktur: eigener Ordner, alles SQL, 100%% Selfmade.
-- Job-Ordner lieferung: eigener Dienstplan/Status, Spieldaten aus SQL.
-- Dienst, Gehalt, Aufgaben und Ketten laufen zentral ueber jobcenter (/dienst, /arbeit, /kette).
local JOB = 'lieferant'
local function cid(src)
    local ok, p = pcall(function() return exports.qbx_core:GetPlayer(src) end)
    if ok and p and p.PlayerData then return p.PlayerData.citizenid end
    return nil
end
local function notify(src, msg, typ)
    TriggerClientEvent('ox_lib:notify', src, { title = 'Eisenach RP', description = msg, type = typ or 'inform' })
end
RegisterCommand('lieferunginfo', function(src)
    local citizenid = cid(src); if not citizenid then return end
    local job = MySQL.single.await('SELECT label, duty_x, duty_y, duty_z FROM rp_jobs WHERE name = ?', { JOB })
    if not job then notify(src, 'Job nicht in SQL gefunden.', 'error'); return end
    local grades = MySQL.query.await('SELECT label, salary_hour FROM rp_job_grades WHERE job = ? ORDER BY grade', { JOB }) or {}
    local parts = {}
    for _, g in ipairs(grades) do parts[#parts + 1] = g.label .. ' ' .. tostring(math.floor(tonumber(g.salary_hour) or 0)) .. ' Euro/Std.' end
    local steps = MySQL.scalar.await('SELECT COUNT(*) FROM rp_job_chain_steps WHERE job = ?', { JOB }) or 0
    notify(src, ('%s: %s. Ketten-Schritte: %d. Dienst /dienst, Arbeit /arbeit, Kette /kette.')
        :format(job.label, table.concat(parts, ', '), tonumber(steps) or 0), 'success')
    TriggerClientEvent('lieferung:waypoint', src, tonumber(job.duty_x), tonumber(job.duty_y), job.label)
end, false)
