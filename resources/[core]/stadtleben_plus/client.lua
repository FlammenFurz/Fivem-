-- Eisenach RP v15 Stadtleben Plus Client: Wegpunkt/Marker, 100% Selfmade.
RegisterNetEvent('stadtleben_plus:waypoint', function(x, y)
    if x and y then SetNewWaypoint(x + 0.0, y + 0.0) end
end)
RegisterNetEvent('stadtleben_plus:speaker', function(on)
    -- Handy-Lautsprecher Anzeige; Voice-Reichweite steuert pma-voice serverseitig/Fallback.
    if on then print('[Eisenach RP] Lautsprecher an') end
end)
RegisterNetEvent('stadtleben_plus:spawnRental', function(model, plate)
    local hash = GetHashKey(model)
    RequestModel(hash)
    while not HasModelLoaded(hash) do Wait(50) end
    local ped = PlayerPedId()
    local coords = GetEntityCoords(ped)
    local veh = CreateVehicle(hash, coords.x + 3.0, coords.y, coords.z, GetEntityHeading(ped), true, false)
    SetVehicleNumberPlateText(veh, plate or 'MIET')
    SetPedIntoVehicle(ped, veh, -1)
    SetModelAsNoLongerNeeded(hash)
end)
