-- Eisenach RP paket Client: Wegpunkt zum Dienstort
RegisterNetEvent('paket:waypoint', function(x, y, label)
    if x and y then SetNewWaypoint(x + 0.0, y + 0.0) end
end)
