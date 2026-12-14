-- Eisenach RP v10 Struktur: eigener Ordner, alles SQL, 100%% Selfmade.
-- Charakter-Menue selbst liefert handy (/charakter), hier Taste/Info.
RegisterCommand('charakterinfo', function(src)
    TriggerClientEvent('ox_lib:notify', src, { title = 'Eisenach RP', description = 'Charakter-Menue: F5 oder /charakter. Handy: Taste I.', type = 'inform' })
end, false)
