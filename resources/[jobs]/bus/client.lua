-- Eisenach RP bus Client: Wegpunkt zum Dienstort
RegisterNetEvent('bus:waypoint', function(x, y, label)
    if x and y then SetNewWaypoint(x + 0.0, y + 0.0) end
end)
