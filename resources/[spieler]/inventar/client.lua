-- Eisenach RP Inventar Client: nur auf Aufruf (/inventar + Taste aus SQL, Standard F2)
RegisterCommand('inventar', function()
    local ok = pcall(function() exports.ox_inventory:openInventory() end)
    if not ok then lib.notify({ title = 'Eisenach RP', description = 'Inventar nicht verfuegbar. /items zeigt alle Items mit Bildern.', type = 'error' }) end
end, false)
CreateThread(function()
    while not exports.datenbank:IsClientReady() do Wait(100) end
    local cfg = exports.datenbank:GetClientConfig('handy')
    local key = (cfg and cfg.Keys and cfg.Keys.inventar) or 'F2'
    RegisterKeyMapping('inventar', 'Inventar oeffnen', 'keyboard', key)
end)
