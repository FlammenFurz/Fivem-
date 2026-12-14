-- Eisenach RP HUD Client: kleines modernes HUD oben rechts (Anzeige: core-NUI)
-- /hud + Taste aus SQL (rp_settings key_hud, Standard F9)
RegisterCommand('hud', function() TriggerEvent('hud:toggle') end, false)
CreateThread(function()
    while not exports.datenbank:IsClientReady() do Wait(100) end
    local cfg = exports.datenbank:GetClientConfig('core')
    local key = (cfg and cfg.Keys and cfg.Keys.hud) or 'F9'
    RegisterKeyMapping('hud', 'HUD ein/aus', 'keyboard', key)
end)
