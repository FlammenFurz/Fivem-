-- Eisenach RP Werkstatt Client: Tuning-Menue (ox_lib)
RegisterNetEvent('werkstatt:tuningMenu', function(plate, rows, installed)
    local done = {}
    for _, r in ipairs(installed or {}) do done[r.tuning_key] = true end
    local options = {}
    for _, part in ipairs(rows or {}) do
        options[#options + 1] = {
            title = part.label .. (done[part.tuning_key] and ' (eingebaut)' or ''),
            description = part.category .. ' - ' .. string.format('%.0f Euro', tonumber(part.price) or 0),
            disabled = done[part.tuning_key] == true,
            onSelect = function() TriggerServerEvent('werkstatt:tuningBuy', plate, part.tuning_key) end,
        }
    end
    lib.registerContext({ id = 'eisenach_tuning', title = 'Tuning ' .. plate, options = options })
    lib.showContext('eisenach_tuning')
end)

RegisterNetEvent('werkstatt:applyTuning', function(part)
    local vehicle = GetVehiclePedIsIn(PlayerPedId(), false)
    if vehicle == 0 then vehicle = GetClosestVehicle(GetEntityCoords(PlayerPedId()), 6.0, 0, 71) end
    if vehicle ~= 0 and tonumber(part.mod_type) and tonumber(part.mod_type) >= 0 then
        SetVehicleModKit(vehicle, 0)
        if tonumber(part.mod_type) == 18 then ToggleVehicleMod(vehicle, 18, true)
        else SetVehicleMod(vehicle, tonumber(part.mod_type), tonumber(part.mod_index) or 0, false) end
    end
end)

