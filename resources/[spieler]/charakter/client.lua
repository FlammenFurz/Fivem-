-- Eisenach RP Charakter Client: Menue nur auf Aufruf (Taste aus SQL, Standard F5)
RegisterCommand('charakter_toggle', function() ExecuteCommand('charakter') end, false)
CreateThread(function()
    while not exports.datenbank:IsClientReady() do Wait(100) end
    local cfg = exports.datenbank:GetClientConfig('handy')
    local key = (cfg and cfg.Keys and cfg.Keys.charakter) or 'F5'
    RegisterKeyMapping('charakter_toggle', 'Charakter-Menue', 'keyboard', key)
end)
