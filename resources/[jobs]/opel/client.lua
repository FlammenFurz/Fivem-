-- Eisenach RP Opel Client: Produktions-Menue, Stationen, Auslieferung
local function notify(msg, typ) lib.notify({ title='Eisenach RP', description=msg, type=typ or 'inform' }) end
RegisterNetEvent('opel:waypoint', function(x, y, label)
    SetNewWaypoint(x, y)
    notify('Naechste Station: ' .. (label or 'Opel-Werk'))
end)
RegisterNetEvent('opel:opelMenu', function(data)
    local options = {}
    local nextStation = nil
    for _, st in ipairs(data.stations) do if st.order == data.step then nextStation = st end end
    options[#options + 1] = {
        title = 'Schicht: ' .. data.shiftVehicles .. '/' .. data.goal .. ' Fahrzeuge',
        description = 'Bonus ' .. string.format('%.0f Euro', data.bonus)
            .. (data.bonusPaid and ' (ausgezahlt)' or '') .. ' | Schichtverdienst '
            .. string.format('%.0f Euro', data.shiftEarnings) .. ' | Qualitaet '
            .. data.quality .. '% | Ausschuss ' .. data.defects,
    }
    for _, st in ipairs(data.stations) do
        local state = st.order < data.step and 'fertig' or (st.order == data.step and 'JETZT' or 'spaeter')
        local gradeHint = data.grade < st.minGrade and (' | braucht Rangstufe ' .. st.minGrade) or ''
        options[#options + 1] = {
            title = st.order .. '. ' .. st.label .. ' [' .. state .. ']',
            description = st.description .. ' | ' .. st.duration .. ' Sek. | '
                .. string.format('%.0f Euro', st.reward) .. ' | +' .. st.xp .. ' XP' .. gradeHint,
            onSelect = function()
                SetNewWaypoint(st.x, st.y)
                if st.order == data.step then
                    TriggerServerEvent('opel:stationStart', st.key)
                else
                    notify('Wegpunkt gesetzt. Reihenfolge beachten, naechste Station ist markiert.')
                end
            end,
        }
    end
    if data.boss and data.team then
        options[#options + 1] = { title = 'Werksleiter: Schichtstaende (' .. #data.team .. ')' }
        for _, r in ipairs(data.team) do
            options[#options + 1] = {
                title = (r.firstname or '?') .. ' ' .. (r.lastname or ''),
                description = 'Schicht ' .. r.shift_vehicles .. ' | gesamt ' .. r.vehicles_completed
                    .. ' | Ausschuss ' .. r.defects .. ' | Station ' .. r.current_step,
            }
        end
    end
    lib.registerContext({ id = 'opel_produktion', title = 'Opel-Werk Eisenach - Produktion', options = options })
    lib.showContext('opel_produktion')
    if nextStation then SetNewWaypoint(nextStation.x, nextStation.y) end
end)
local deliveryVehicle = nil
RegisterNetEvent('opel:stationWork', function(st, finishedModel)
    if st.isDelivery then
        local hash = GetHashKey(finishedModel or 'asea')
        RequestModel(hash)
        local t = 0
        while not HasModelLoaded(hash) and t < 100 do Wait(50); t = t + 1 end
        local c = GetEntityCoords(PlayerPedId())
        deliveryVehicle = CreateVehicle(hash, c.x + 3.0, c.y, c.z, st.heading or 90.0, true, false)
        SetVehicleNumberPlateText(deliveryVehicle, 'OPEL-NEU')
        SetPedIntoVehicle(PlayerPedId(), deliveryVehicle, -1)
        SetNewWaypoint(st.x, st.y)
        notify('Fertiges Fahrzeug: fahre es auf den Auslieferungsplatz und bleibe dort stehen.', 'success')
        CreateThread(function()
            local waited = 0
            while deliveryVehicle and DoesEntityExist(deliveryVehicle) and waited < 300 do
                Wait(1000); waited = waited + 1
                local veh = GetVehiclePedIsIn(PlayerPedId(), false)
                local pos = GetEntityCoords(PlayerPedId())
                if veh == deliveryVehicle and #(pos - vector3(st.x, st.y, st.z)) < 6.0
                    and GetEntitySpeed(veh) < 1.0 then
                    local doneVeh = deliveryVehicle
                    deliveryVehicle = nil
                    TriggerServerEvent('opel:stationDone', st.key, true)
                    Wait(1500)
                    if DoesEntityExist(doneVeh) then DeleteVehicle(doneVeh) end
                    return
                end
            end
            if deliveryVehicle then
                notify('Auslieferung abgebrochen. Mit /opel neu starten.', 'warning')
                if DoesEntityExist(deliveryVehicle) then DeleteVehicle(deliveryVehicle) end
                deliveryVehicle = nil
                TriggerServerEvent('opel:stationDone', st.key, false)
            end
        end)
        return
    end
    local ok = lib.progressBar({
        duration = math.max(1000, st.duration * 1000),
        label = st.label .. ' ...',
        useWhileDead = false,
        canCancel = true,
        disable = { move = true, car = true, combat = true },
        anim = { dict = 'mini@repair', clip = 'fixing_a_ped' },
    })
    TriggerServerEvent('opel:stationDone', st.key, false)
    if not ok then notify('Abgebrochen.', 'warning') end
end)
