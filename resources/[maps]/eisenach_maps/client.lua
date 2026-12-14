-- Eisenach RP Mapping Client: Props spawnen, Marker, Teleport-Innenraeume [E].
local spawned, interiors = {}, {}
local function spawnProps()
    local props = lib.callback.await('eisenach_maps:getProps', false) or {}
    for _, p in ipairs(props) do
        local model = joaat(p.model)
        RequestModel(model)
        local t = GetGameTimer() + 3000
        while not HasModelLoaded(model) and GetGameTimer() < t do Wait(10) end
        if HasModelLoaded(model) then
            local obj = CreateObject(model, p.x + 0.0, p.y + 0.0, p.z + 0.0, false, false, false)
            SetEntityHeading(obj, p.heading + 0.0)
            FreezeEntityPosition(obj, true)
            SetEntityAsMissionEntity(obj, true, true)
            spawned[#spawned + 1] = obj
        end
    end
end
CreateThread(function()
    Wait(2000)
    spawnProps()
    interiors = lib.callback.await('eisenach_maps:getInteriors', false) or {}
    while true do
        local ped, coords, sleep = PlayerPedId(), GetEntityCoords(PlayerPedId()), 1000
        for _, it in ipairs(interiors) do
            local dIn = #(coords - vector3(it.x + 0.0, it.y + 0.0, it.z + 0.0))
            local dOut = #(coords - vector3(it.ix + 0.0, it.iy + 0.0, it.iz + 0.0))
            if dIn < 12.0 or dOut < 12.0 then
                sleep = 0
                local tx, ty, tz = dIn < dOut and it.x or it.ix, dIn < dOut and it.y or it.iy, dIn < dOut and it.z or it.iz
                DrawMarker(1, tx + 0.0, ty + 0.0, tz - 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.2, 1.2, 0.4, 46, 125, 50, 160, false, true, 2, false, nil, nil, false)
                if (dIn < 1.6 or dOut < 1.6) and IsControlJustReleased(0, 38) then
                    DoScreenFadeOut(300) Wait(350)
                    if dIn < dOut then SetEntityCoords(ped, it.ix + 0.0, it.iy + 0.0, it.iz + 0.0) SetEntityHeading(ped, it.iheading + 0.0)
                    else SetEntityCoords(ped, it.x + 0.0, it.y + 0.0, it.z + 0.0) SetEntityHeading(ped, it.heading + 0.0) end
                    Wait(300) DoScreenFadeIn(300)
                end
            end
        end
        Wait(sleep)
    end
end)
AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    for _, obj in ipairs(spawned) do if DoesEntityExist(obj) then DeleteObject(obj) end end
end)
