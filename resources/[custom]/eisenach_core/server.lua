-- Spieldaten aus SQL (eisenach_db-Cache), Reload per /dbreload
CreateThread(function() while not exports.eisenach_db:IsReady() do Wait(100) end Config = exports.eisenach_db:GetConfig('eisenach_core') end)
AddEventHandler('eisenach_db:reloaded', function() Config = exports.eisenach_db:GetConfig('eisenach_core') end)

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

-- Login: Spieler/Charakter/Konto/Beduerfnisse in SQL anlegen und laden
local function onLogin(src)
    local p = player(src); if not p then return end
    local citizenid = p.PlayerData.citizenid
    local license = p.PlayerData.license or ''
    local charinfo = p.PlayerData.charinfo or {}
    MySQL.insert.await('INSERT INTO rp_players (license, name) VALUES (?, ?) ON DUPLICATE KEY UPDATE name = VALUES(name), last_seen = CURRENT_TIMESTAMP',
        { license, GetPlayerName(src) or '' })
    local phone = '0171' .. tostring(math.random(1000000, 9999999))
    MySQL.insert.await([[INSERT INTO rp_characters (citizenid, license, firstname, lastname, phone, job, job_grade)
        VALUES (?, ?, ?, ?, ?, ?, ?) ON DUPLICATE KEY UPDATE firstname = VALUES(firstname), lastname = VALUES(lastname)]],
        { citizenid, license, charinfo.firstname or 'Max', charinfo.lastname or 'Mustermann', phone,
          (p.PlayerData.job and p.PlayerData.job.name) or 'arbeitslos',
          (p.PlayerData.job and p.PlayerData.job.grade and p.PlayerData.job.grade.level) or 0 })
    ensureAccount(citizenid)
    MySQL.insert.await('INSERT IGNORE INTO rp_needs (citizenid) VALUES (?)', { citizenid })
    local ban = MySQL.single.await('SELECT * FROM rp_admin_bans WHERE license = ? AND (expires_at IS NULL OR expires_at > NOW())', { license })
    if ban then DropPlayer(src, 'Du bist gebannt: ' .. ban.reason) return end
    log('login', citizenid, GetPlayerName(src) .. ' eingeloggt')
    notify(src, 'Willkommen in Eisenach RP! /hilfe fuer alle Befehle.')
    pushHud(src)
end
function pushHud(src)
    local citizenid = cid(src); if not citizenid then return end
    local acc = ensureAccount(citizenid)
    local needs = MySQL.single.await('SELECT * FROM rp_needs WHERE citizenid = ?', { citizenid }) or { hunger = 100, thirst = 100, stress = 0 }
    local p = player(src)
    TriggerClientEvent('eisenach_core:hud', src, {
        cash = tonumber(acc.cash), balance = tonumber(acc.balance),
        hunger = needs.hunger, thirst = needs.thirst, stress = needs.stress,
        job = (p and p.PlayerData.job and p.PlayerData.job.label) or 'Arbeitslos',
        id = src,
    })
end
exports('PushHud', pushHud)
exports('AddMoney', function(citizenid, kind, amount, reason) return addMoney(citizenid, kind, amount, reason) end)
exports('RemoveMoney', function(citizenid, kind, amount, reason) return removeMoney(citizenid, kind, amount, reason) end)
exports('Log', log)
AddEventHandler('QBCore:Server:PlayerLoaded', function(p) if p and p.PlayerData then onLogin(p.PlayerData.source) end end)
RegisterNetEvent('eisenach_core:ready', function() onLogin(source) end)
AddEventHandler('playerDropped', function()
    local citizenid = cid(source)
    if citizenid then
        local ped = GetPlayerPed(source); local c = GetEntityCoords(ped)
        MySQL.update.await('UPDATE rp_characters SET position = ? WHERE citizenid = ?',
            { string.format('%.1f,%.1f,%.1f', c.x, c.y, c.z), citizenid })
        MySQL.update.await('UPDATE rp_player_jobs SET on_duty = 0 WHERE citizenid = ?', { citizenid })
        log('logout', citizenid, 'ausgeloggt')
    end
end)
-- Beduerfnisse sinken langsam (SQL)
CreateThread(function()
    while true do
        Wait((Config.NeedsTickMinutes or 5) * 60000)
        MySQL.update.await('UPDATE rp_needs SET hunger = GREATEST(0, hunger - ?), thirst = GREATEST(0, thirst - ?)', { Config.HungerLoss, Config.ThirstLoss })
        for _, src in ipairs(GetPlayers()) do
            local s = tonumber(src); pushHud(s)
            local citizenid = cid(s)
            if citizenid then
                local n = MySQL.single.await('SELECT * FROM rp_needs WHERE citizenid = ?', { citizenid })
                if n and (n.hunger <= 15 or n.thirst <= 15) then notify(s, 'Du hast Hunger/Durst! Etwas essen und trinken (/essen, /trinken).', 'warning') end
            end
        end
    end
end)
-- Ankuendigungen
CreateThread(function()
    local i = 1
    while true do
        Wait((Config.AnnounceMinutes or 15) * 60000)
        TriggerClientEvent('ox_lib:notify', -1, { title = 'Eisenach RP', description = Config.Announcements[i], type = 'inform' })
        i = i % #Config.Announcements + 1
    end
end)
RegisterCommand('konto', function(src)
    local citizenid = cid(src); if not citizenid then return end
    local acc = ensureAccount(citizenid)
    notify(src, ('Bargeld: %s | Konto: %s | IBAN: %s'):format(euro(acc.cash), euro(acc.balance), acc.iban))
end, false)
RegisterCommand('spielerliste', function(src)
    notify(src, 'Spieler online: ' .. #GetPlayers())
end, false)

-- v5: Staedte Eisenach (Hauptstadt) + Gotha, alles aus SQL (rp_cities,
-- rp_locations.city_key, rp_transport_routes). /dbreload laedt neue Daten.
local function cityAt(x, y)
    local best, bestDist
    for _, c in ipairs(Config.Cities or {}) do
        local dx, dy = x - c.x, y - c.y
        local dist = math.sqrt(dx * dx + dy * dy)
        if not bestDist or dist < bestDist then best, bestDist = c, dist end
    end
    return best, bestDist
end
local function sendCityMenu(src, onlyCity)
    local citizenid = cid(src); if not citizenid then return end
    local c = GetEntityCoords(GetPlayerPed(src))
    local current = cityAt(c.x, c.y)
    local places = {}
    for _, place in ipairs(Config.CityPlaces or {}) do
        if not onlyCity or place.city == onlyCity then places[#places + 1] = place end
    end
    TriggerClientEvent('eisenach_core:cityMenu', src, {
        cities = Config.Cities or {}, places = places,
        routes = Config.TransportRoutes or {},
        currentCity = current and current.key or nil,
        currentCityName = current and current.name or nil,
        onlyCity = onlyCity,
    })
end
RegisterCommand('stadt', function(src) sendCityMenu(src, nil) end, false)
RegisterCommand('gotha', function(src) sendCityMenu(src, 'gotha') end, false)
RegisterCommand('verbindung', function(src) sendCityMenu(src, nil) end, false)
RegisterCommand('orte', function(src, args)
    local citizenid = cid(src); if not citizenid then return end
    local filter = args[1] and args[1]:lower() or nil
    local c = GetEntityCoords(GetPlayerPed(src))
    local current = cityAt(c.x, c.y)
    if current then notify(src, 'Du bist in/bei: ' .. current.name .. (current.isCapital and ' (Hauptstadt)' or '')) end
    local nearest, nearestDist
    for _, place in ipairs(Config.Places) do
        if not filter or place.city == filter then
            local dx, dy, dz = c.x - place.x, c.y - place.y, c.z - place.z
            local dist = math.sqrt(dx * dx + dy * dy + dz * dz)
            notify(src, '[' .. (place.city or 'eisenach') .. '] ' .. place.name .. ' - ' .. math.floor(dist) .. ' m')
            if not nearestDist or dist < nearestDist then nearest, nearestDist = place, dist end
        end
    end
    if nearest and nearestDist <= 30.0 and cooldown(src, 'stadt_ort', 300) then
        pcall(function() exports.eisenach_wirtschaft:AddDailyProgress(citizenid, 'stadt', 1) end)
        notify(src, 'Tagesaufgabe Stadt: ' .. nearest.name .. ' besucht.', 'success')
    end
end, false)
-- Bus/Taxi/Strassenbahn: serverseitig geprueft (Abfahrtsort, Geld/Fahrkarte,
-- Cooldown), Fahrt in rp_transport_trips protokolliert, Ankunft am Zielort.
local travelling = {}
RegisterNetEvent('eisenach_core:travel', function(routeKey)
    local src = source
    local citizenid = cid(src); if not citizenid then return end
    if travelling[src] then notify(src, 'Du bist schon unterwegs.', 'warning') return end
    local route
    for _, r in ipairs(Config.TransportRoutes or {}) do
        if r.key == routeKey then route = r end
    end
    if not route then notify(src, 'Linie nicht gefunden. /verbindung', 'error') return end
    if not near(src, route.from.x, route.from.y, route.from.z,
        Config.TransportDepartureDistance or 12.0) then
        notify(src, 'Abfahrt ist an: ' .. route.from.name, 'error')
        TriggerClientEvent('eisenach_core:waypoint', src, route.from.x, route.from.y, route.from.name)
        return
    end
    if not cooldown(src, 'transport', Config.TransportCooldownSec or 30) then
        notify(src, 'Bitte kurz warten, die naechste Fahrt kommt gleich.', 'warning') return
    end
    local paidWith, paid = 'bargeld', 0
    local ticketItem = Config.TransportTicketItem
    local ticket = ticketItem and route.type == 'bus' and MySQL.single.await(
        'SELECT id, amount FROM rp_inventory_extra WHERE citizenid = ? AND item = ? AND amount > 0',
        { citizenid, ticketItem }) or nil
    if ticket then
        MySQL.update.await('UPDATE rp_inventory_extra SET amount = amount - 1 WHERE id = ?', { ticket.id })
        pcall(function() exports.ox_inventory:RemoveItem(src, ticketItem, 1) end)
        paidWith = 'fahrkarte'
    elseif route.price > 0 then
        if not removeMoney(citizenid, 'cash', route.price, 'Fahrt: ' .. route.label) then
            notify(src, 'Fahrt kostet ' .. euro(route.price) .. ' (Bargeld) oder Fahrkarte am Kiosk.', 'error')
            return
        end
        paid = route.price
    end
    local tripId = MySQL.insert.await(
        'INSERT INTO rp_transport_trips (citizenid, route_key, price, paid_with) VALUES (?, ?, ?, ?)',
        { citizenid, route.key, paid, paidWith })
    travelling[src] = tripId
    notify(src, route.label .. ' - Fahrt dauert ca. ' .. route.duration .. ' Sek. '
        .. (paidWith == 'fahrkarte' and '(Fahrkarte eingeloest)' or ''), 'success')
    log('transport', citizenid, route.key .. ' Fahrt #' .. tripId)
    SetTimeout(math.max(5, route.duration) * 1000, function()
        travelling[src] = nil
        local ped = GetPlayerPed(src)
        if ped == 0 or cid(src) ~= citizenid then
            MySQL.update.await("UPDATE rp_transport_trips SET status = 'abgebrochen' WHERE id = ?", { tripId })
            return
        end
        SetEntityCoords(ped, route.to.x, route.to.y, route.to.z, false, false, false, false)
        MySQL.update.await(
            "UPDATE rp_transport_trips SET status = 'angekommen', arrived_at = CURRENT_TIMESTAMP WHERE id = ?",
            { tripId })
        notify(src, 'Angekommen: ' .. route.to.name .. '. /stadt fuer alle Orte hier.', 'success')
    end)
end)
