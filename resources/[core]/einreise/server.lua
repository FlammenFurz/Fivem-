-- Eisenach RP v13 Einreise/Whitelist: Bewerbung in SQL, Team entscheidet,
-- Annahme traegt die Lizenz in rp_whitelist ein. 100% Selfmade.
local function cid(src)
    local ok, p = pcall(function() return exports.qbx_core:GetPlayer(src) end)
    if ok and p and p.PlayerData then return p.PlayerData.citizenid end
    return nil
end
local function notify(src, msg, typ)
    TriggerClientEvent('ox_lib:notify', src, { title = 'Einreise Eisenach RP', description = msg, type = typ or 'inform' })
end
local function licenseOf(src)
    for _, id in ipairs(GetPlayerIdentifiers(src)) do
        if id:sub(1, 8) == 'license:' then return id end
    end
    return nil
end
RegisterCommand('einreise', function(src, args)
    local citizenid = cid(src); if not citizenid then return end
    if args[1] == 'liste' or args[1] == 'annehmen' or args[1] == 'ablehnen' then
        if not IsPlayerAceAllowed(src, 'eisenach.admin') then notify(src, 'Nur Admins.', 'error') return end
        if args[1] == 'liste' then
            local rows = MySQL.query.await("SELECT id, citizenid, LEFT(text, 80) AS kurz FROM rp_einreise_applications WHERE status = 'offen' ORDER BY id LIMIT 10") or {}
            if #rows == 0 then notify(src, 'Keine offenen Einreise-Bewerbungen.') return end
            for _, r in ipairs(rows) do notify(src, ('#%d %s: %s'):format(r.id, r.citizenid, r.kurz)) end
            return
        end
        local id = tonumber(args[2]); if not id then notify(src, '/einreise annehmen|ablehnen ID', 'error') return end
        local app = MySQL.single.await('SELECT * FROM rp_einreise_applications WHERE id = ?', { id })
        if not app then notify(src, 'Bewerbung nicht gefunden.', 'error') return end
        local status = args[1] == 'annehmen' and 'angenommen' or 'abgelehnt'
        MySQL.update.await('UPDATE rp_einreise_applications SET status = ?, decided_by = ?, decided_at = NOW() WHERE id = ?', { status, citizenid, id })
        if status == 'angenommen' and app.license then
            MySQL.insert.await('INSERT IGNORE INTO rp_whitelist (license, note) VALUES (?, ?)', { app.license, 'Einreise #' .. id })
        end
        notify(src, 'Bewerbung #' .. id .. ' ' .. status .. '.', 'success')
        return
    end
    local app = MySQL.single.await('SELECT status FROM rp_einreise_applications WHERE citizenid = ? ORDER BY id DESC LIMIT 1', { citizenid })
    TriggerClientEvent('einreise:menu', src, { status = app and app.status or 'keine Bewerbung' })
end, false)
RegisterNetEvent('einreise:apply', function(text)
    local src = source
    local citizenid = cid(src); if not citizenid then return end
    text = tostring(text or ''):sub(1, 1000)
    if #text < 30 then notify(src, 'Bewerbung zu kurz (mind. 30 Zeichen).', 'error') return end
    local open = MySQL.single.await("SELECT id FROM rp_einreise_applications WHERE citizenid = ? AND status = 'offen'", { citizenid })
    if open then notify(src, 'Du hast schon eine offene Bewerbung.', 'error') return end
    MySQL.insert.await('INSERT INTO rp_einreise_applications (citizenid, license, text) VALUES (?, ?, ?)', { citizenid, licenseOf(src), text })
    notify(src, 'Bewerbung gesendet. Das Team meldet sich.', 'success')
end)
