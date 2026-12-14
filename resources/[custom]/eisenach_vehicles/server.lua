-- Spieldaten aus SQL (eisenach_db-Cache), Reload per /dbreload
CreateThread(function() while not exports.eisenach_db:IsReady() do Wait(100) end Config = exports.eisenach_db:GetConfig('eisenach_vehicles') end)
AddEventHandler('eisenach_db:reloaded', function() Config = exports.eisenach_db:GetConfig('eisenach_vehicles') end)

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

local function plateGen()
    return 'EA-' .. tostring(math.random(1000, 9999))
end
local function nearDealer(src)
    for _, d in ipairs(Config.Dealers or { Config.Dealer }) do
        if near(src, d.x, d.y, d.z, 15.0) then return d end
    end
    return nil
end
RegisterCommand('autohaus', function(src)
    if not nearDealer(src) then notify(src, 'Du musst im Autohaus sein (Eisenach oder Gotha, /stadt).', 'error') return end
    local rows = MySQL.query.await('SELECT * FROM rp_vehicles_catalog ORDER BY price') or {}
    TriggerClientEvent('eisenach_vehicles:catalog', src, rows)
end, false)
RegisterNetEvent('eisenach_vehicles:buy', function(model)
    local src = source; local citizenid = cid(src); if not citizenid then return end
    local dealer = nearDealer(src)
    if not dealer then return end
    local row = MySQL.single.await('SELECT * FROM rp_vehicles_catalog WHERE model = ?', { model })
    if not row then return end
    local lic = MySQL.single.await("SELECT * FROM rp_licenses WHERE citizenid = ? AND type = 'fuehrerschein_b'", { citizenid })
    if not lic then notify(src, 'Du brauchst den Fuehrerschein Klasse B (Fahrschule).', 'error') return end
    if not removeMoney(citizenid, 'balance', tonumber(row.price), 'Fahrzeugkauf ' .. row.label) then
        notify(src, 'Nicht genug Guthaben: ' .. euro(row.price), 'error') return
    end
    local plate = plateGen()
    local homeGarage = dealer.city == 'gotha' and 'gotha_bahnhof' or 'bahnhof'
    local id = MySQL.insert.await('INSERT INTO rp_player_vehicles (citizenid, model, plate, garage) VALUES (?, ?, ?, ?)',
        { citizenid, model, plate, homeGarage })
    MySQL.insert.await('INSERT INTO rp_vehicle_keys (vehicle_id, citizenid) VALUES (?, ?)', { id, citizenid })
    notify(src, row.label .. ' gekauft, Kennzeichen ' .. plate .. '. Steht in der Garage '
        .. (dealer.city == 'gotha' and 'Bahnhof Gotha.' or 'Bahnhof Eisenach.'), 'success')
    log('fahrzeug', citizenid, 'Gekauft: ' .. model .. ' ' .. plate)
end)
RegisterNetEvent('eisenach_vehicles:garage', function(garageId)
    local src = source; local citizenid = cid(src); if not citizenid then return end
    local rows = MySQL.query.await("SELECT * FROM rp_player_vehicles WHERE citizenid = ? AND garage = ? AND state = 'garage'", { citizenid, garageId }) or {}
    TriggerClientEvent('eisenach_vehicles:garageMenu', src, garageId, rows)
end)
RegisterNetEvent('eisenach_vehicles:spawn', function(vehicleId, garageId)
    local src = source; local citizenid = cid(src); if not citizenid then return end
    local veh = MySQL.single.await('SELECT * FROM rp_player_vehicles WHERE id = ? AND citizenid = ? AND garage = ?', { vehicleId, citizenid, garageId })
    if not veh then return end
    local g
    for _, row in ipairs(Config.Garages) do if row.id == garageId then g = row end end
    if not g or not near(src, g.x, g.y, g.z, 20.0) then return end
    MySQL.update.await("UPDATE rp_player_vehicles SET state = 'draussen' WHERE id = ?", { vehicleId })
    TriggerClientEvent('eisenach_vehicles:spawnClient', src, veh.model, veh.plate, veh.fuel, g.x, g.y, g.z)
end)
RegisterCommand('einparken', function(src, args)
    local citizenid = cid(src); if not citizenid then return end
    local plate = (args[1] or ''):upper()
    local veh = plate ~= '' and MySQL.single.await(
        'SELECT * FROM rp_player_vehicles WHERE plate = ? AND citizenid = ?', { plate, citizenid })
    if not veh then notify(src, '/einparken KENNZEICHEN (an einer Garage stehen)', 'error') return end
    local garage = nil
    for _, g in ipairs(Config.Garages) do
        if near(src, g.x, g.y, g.z, 20.0) then garage = g end
    end
    if not garage then notify(src, 'Du musst an einer Garage stehen.', 'error') return end
    MySQL.update.await("UPDATE rp_player_vehicles SET state = 'garage', garage = ? WHERE id = ?", { garage.id, veh.id })
    MySQL.insert.await('INSERT INTO rp_vehicle_service_log (vehicle_id, plate, citizenid, service, detail) VALUES (?, ?, ?, ?, ?)',
        { veh.id, veh.plate, citizenid, 'einparken', garage.name })
    TriggerClientEvent('eisenach_vehicles:deleteCurrent', src, veh.plate)
    notify(src, veh.plate .. ' eingeparkt: ' .. garage.name, 'success')
end, false)
RegisterCommand('fahrzeuge', function(src)
    local citizenid = cid(src); if not citizenid then return end
    local rows = MySQL.query.await([[SELECT v.*, c.label FROM rp_player_vehicles v
        LEFT JOIN rp_vehicles_catalog c ON c.model = v.model
        WHERE v.citizenid = ? ORDER BY v.id]], { citizenid }) or {}
    TriggerClientEvent('eisenach_vehicles:myVehicles', src, rows, Config.Garages,
        Config.GarageTransferFee or 50, Config.RepairPrice or 150)
end, false)
RegisterCommand('fahrzeugmenu', function(src) TriggerEvent('eisenach_vehicles:menuFor', src) end, false)
RegisterNetEvent('eisenach_vehicles:fuel', function(plate, fuel)
    local citizenid = cid(source); if not citizenid then return end
    MySQL.update.await('UPDATE rp_player_vehicles SET fuel = ? WHERE plate = ? AND citizenid = ?',
        { math.max(0, math.min(100, tonumber(fuel) or 0)), (plate or ''):gsub('%s+', ''), citizenid })
end)
RegisterCommand('tanken', function(src, args)
    local citizenid = cid(src); local liters = math.min(tonumber(args[1]) or 20, 60)
    if not citizenid then return end
    local cost = math.floor(liters * Config.FuelPricePerLiter * 100) / 100
    if removeMoney(citizenid, 'cash', cost, 'Tanken') then
        notify(src, liters .. ' Liter getankt fuer ' .. euro(cost) .. '.', 'success')
    else notify(src, 'Nicht genug Bargeld: ' .. euro(cost), 'error') end
end, false)
RegisterCommand('abschlepphof', function(src, args)
    local citizenid = cid(src); if not citizenid then return end
    local rows = MySQL.query.await("SELECT * FROM rp_player_vehicles WHERE citizenid = ? AND state = 'abgeschleppt'", { citizenid }) or {}
    if #rows == 0 then notify(src, 'Keine abgeschleppten Fahrzeuge.') return end
    local veh = rows[1]
    if removeMoney(citizenid, 'cash', Config.Impound.fee, 'Abschlepphof') then
        MySQL.update.await("UPDATE rp_player_vehicles SET state = 'garage', garage = 'bahnhof', impound_fee = 0 WHERE id = ?", { veh.id })
        notify(src, veh.plate .. ' ausgeloest, steht in Garage Bahnhof.', 'success')
    else notify(src, 'Ausloesegebuehr: ' .. euro(Config.Impound.fee), 'error') end
end, false)
exports('FindByPlate', function(plate)
    return MySQL.single.await('SELECT v.*, c.firstname, c.lastname FROM rp_player_vehicles v LEFT JOIN rp_characters c ON c.citizenid = v.citizenid WHERE v.plate = ?', { plate })
end)

AddEventHandler('eisenach_vehicles:menuFor', function(src)
    local citizenid = cid(src); if not citizenid then return end
    local rows = MySQL.query.await([[SELECT v.*, c.label FROM rp_player_vehicles v
        LEFT JOIN rp_vehicles_catalog c ON c.model = v.model
        WHERE v.citizenid = ? ORDER BY v.id]], { citizenid }) or {}
    TriggerClientEvent('eisenach_vehicles:myVehicles', src, rows, Config.Garages,
        Config.GarageTransferFee or 50, Config.RepairPrice or 150)
end)
local function ownVehicle(src, vehicleId)
    local citizenid = cid(src); if not citizenid then return nil end
    return MySQL.single.await('SELECT * FROM rp_player_vehicles WHERE id = ? AND citizenid = ?',
        { tonumber(vehicleId) or 0, citizenid }), citizenid
end
RegisterNetEvent('eisenach_vehicles:rename', function(vehicleId, nickname)
    local src = source
    local veh, citizenid = ownVehicle(src, vehicleId)
    nickname = tostring(nickname or ''):sub(1, 64)
    if not veh or nickname == '' then return end
    MySQL.update.await('UPDATE rp_player_vehicles SET nickname = ? WHERE id = ?', { nickname, veh.id })
    MySQL.insert.await('INSERT INTO rp_vehicle_service_log (vehicle_id, plate, citizenid, service, detail) VALUES (?, ?, ?, ?, ?)',
        { veh.id, veh.plate, citizenid, 'umbenennen', nickname })
    notify(src, veh.plate .. ' heisst jetzt: ' .. nickname, 'success')
end)
RegisterNetEvent('eisenach_vehicles:transferGarage', function(vehicleId, garageId)
    local src = source
    local veh, citizenid = ownVehicle(src, vehicleId)
    if not veh then return end
    if veh.state ~= 'garage' then notify(src, 'Nur eingeparkte Fahrzeuge koennen die Garage wechseln.', 'error') return end
    local target = nil
    for _, g in ipairs(Config.Garages) do if g.id == garageId then target = g end end
    if not target or target.id == veh.garage then return end
    local fee = Config.GarageTransferFee or 50
    if not removeMoney(citizenid, 'balance', fee, 'Garagenwechsel ' .. veh.plate) then
        notify(src, 'Nicht genug Guthaben: ' .. euro(fee), 'error') return
    end
    MySQL.update.await('UPDATE rp_player_vehicles SET garage = ? WHERE id = ?', { target.id, veh.id })
    MySQL.insert.await('INSERT INTO rp_vehicle_service_log (vehicle_id, plate, citizenid, service, detail, cost) VALUES (?, ?, ?, ?, ?, ?)',
        { veh.id, veh.plate, citizenid, 'garagenwechsel', target.name, fee })
    notify(src, veh.plate .. ' steht jetzt in: ' .. target.name .. ' (' .. euro(fee) .. ')', 'success')
end)
RegisterNetEvent('eisenach_vehicles:serviceHistory', function(vehicleId)
    local src = source
    local veh = ownVehicle(src, vehicleId)
    if not veh then return end
    local rows = MySQL.query.await([[SELECT service, detail, cost, created_at FROM rp_vehicle_service_log
        WHERE vehicle_id = ? ORDER BY id DESC LIMIT 15]], { veh.id }) or {}
    TriggerClientEvent('eisenach_vehicles:history', src, veh, rows)
end)
RegisterCommand('werkstatt', function(src, args)
    local citizenid = cid(src); if not citizenid then return end
    local plate = (args[1] or ''):upper()
    local veh = plate ~= '' and MySQL.single.await(
        'SELECT * FROM rp_player_vehicles WHERE plate = ? AND citizenid = ?', { plate, citizenid })
    if not veh then notify(src, '/werkstatt KENNZEICHEN (an der Werkbank/Werkstatt stehen)', 'error') return end
    local atWorkshop, nearestWorkshop, nearestDist = false, nil, nil
    local c = GetEntityCoords(GetPlayerPed(src))
    for _, w in ipairs(Config.Workshops or { Config.Workshop }) do
        if w and near(src, w.x, w.y, w.z, 25.0) then atWorkshop = true end
        if w then
            local dx, dy = c.x - w.x, c.y - w.y
            local dist = dx * dx + dy * dy
            if not nearestDist or dist < nearestDist then nearestWorkshop, nearestDist = w, dist end
        end
    end
    if not atWorkshop then
        notify(src, 'Du musst an einer Werkstatt stehen (Eisenach oder Gotha).', 'error')
        if nearestWorkshop then
            TriggerClientEvent('eisenach_vehicles:waypoint', src, nearestWorkshop.x, nearestWorkshop.y)
        end
        return
    end
    local price = Config.RepairPrice or 150
    if not removeMoney(citizenid, 'balance', price, 'Werkstatt ' .. veh.plate) then
        notify(src, 'Reparatur kostet ' .. euro(price) .. ', nicht genug Guthaben.', 'error') return
    end
    MySQL.update.await([[UPDATE rp_player_vehicles SET body_health = 1000, engine_health = 1000,
        last_service_at = CURRENT_TIMESTAMP WHERE id = ?]], { veh.id })
    MySQL.insert.await('INSERT INTO rp_vehicle_service_log (vehicle_id, plate, citizenid, service, detail, cost) VALUES (?, ?, ?, ?, ?, ?)',
        { veh.id, veh.plate, citizenid, 'reparatur', 'Karosserie und Motor instand gesetzt', price })
    TriggerClientEvent('eisenach_vehicles:repairCurrent', src, veh.plate)
    notify(src, veh.plate .. ' repariert fuer ' .. euro(price) .. '.', 'success')
end, false)
