-- Eisenach RP v10 Struktur: eigener Ordner, alles SQL, 100%% Selfmade.
-- HUD-Steuerung: Anzeige selbst rendert core (NUI), hier Taste/Befehl.
RegisterCommand('hudinfo', function(src)
    TriggerClientEvent('ox_lib:notify', src, { title = 'Eisenach RP',
        description = 'HUD klein oben rechts: /hud oder Taste aus SQL (Standard F9). Handy I, Charakter F5, Inventar F2.', type = 'inform' })
end, false)
