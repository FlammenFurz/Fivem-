-- Eisenach RP muell Client: Wegpunkt zum Dienstort
RegisterNetEvent('muell:waypoint', function(x, y, label)
    if x and y then SetNewWaypoint(x + 0.0, y + 0.0) end
end)
