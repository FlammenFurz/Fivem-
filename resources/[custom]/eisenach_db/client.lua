-- Empfaengt die Spieldaten (Orte/Texte/Einstellungen) vom Server,
-- der sie aus SQL laedt. Andere Resources holen ihre Config per Export.
local configs = nil
RegisterNetEvent('eisenach_db:sync', function(data)
    configs = data
end)
CreateThread(function()
    TriggerServerEvent('eisenach_db:requestSync')
end)
exports('IsClientReady', function() return configs ~= nil end)
exports('GetClientConfig', function(name)
    if not configs then return nil end
    return configs[name]
end)
