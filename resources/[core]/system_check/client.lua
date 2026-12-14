-- Eisenach RP v16 Systemcheck Client: Ergebnis-Anzeige, 100% Selfmade.
RegisterNetEvent('system_check:result', function(okCount, warnCount)
    print(('[Eisenach RP] Systemcheck: %s OK, %s Warnungen'):format(okCount or 0, warnCount or 0))
end)
