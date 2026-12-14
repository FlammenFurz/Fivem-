
-- Gemeinsame Client-Hilfen
local function notify(msg, typ)
    lib.notify({ title = 'Eisenach RP', description = msg, type = typ or 'inform' })
end
local function blip(x, y, z, sprite, color, name, scale)
    local b = AddBlipForCoord(x, y, z)
    SetBlipSprite(b, sprite); SetBlipColour(b, color); SetBlipScale(b, scale or 0.8)
    SetBlipAsShortRange(b, true)
    BeginTextCommandSetBlipName('STRING'); AddTextComponentString(name); EndTextCommandSetBlipName(b)
    return b
end
-- Interaktionspunkt mit [E]
local function point(x, y, z, label, onUse, dist)
    CreateThread(function()
        local shown = false
        while true do
            local sleep = 800
            local c = GetEntityCoords(PlayerPedId())
            local d = #(c - vector3(x, y, z))
            if d < (dist or 25.0) then
                sleep = 0
                DrawMarker(2, x, y, z + 0.4, 0.0, 0.0, 0.0, 0.0, 180.0, 0.0, 0.35, 0.35, 0.35, 46, 160, 67, 180, false, true, 2, false, nil, nil, false)
                if d < 2.2 then
                    if not shown then lib.showTextUI('[E] ' .. label); shown = true end
                    if IsControlJustReleased(0, 38) then onUse() end
                elseif shown then lib.hideTextUI(); shown = false end
            elseif shown then lib.hideTextUI(); shown = false end
            Wait(sleep)
        end
    end)
end

CreateThread(function()
    while not exports.eisenach_db:IsClientReady() do Wait(100) end
    Config = exports.eisenach_db:GetClientConfig('eisenach_jobs')
    for _, jc in ipairs(Config.JobCenters or { Config.JobCenter }) do
        blip(jc.x, jc.y, jc.z, 351, 2, jc.name or 'Jobcenter')
        point(jc.x, jc.y, jc.z, jc.name or 'Jobcenter', function() ExecuteCommand('jobcenter') end)
    end
    for _, st in ipairs(Config.OpelStations or {}) do
        point(st.x, st.y, st.z, 'Opel: ' .. st.label, function()
            TriggerServerEvent('eisenach_jobs:stationStart', st.key)
        end, 30.0)
    end
end)
local function euro(v) return string.format('%.0f Euro', tonumber(v) or 0) end
local function salaryText(j)
    if tonumber(j.salary_min) == tonumber(j.salary_max) then return euro(j.salary_min) .. '/Std.' end
    return euro(j.salary_min) .. ' - ' .. euro(j.salary_max) .. '/Std.'
end

-- Jobcenter: nur normale Jobs, direkt annehmbar (Fraktionen nur /fraktion)
RegisterNetEvent('eisenach_jobs:menu', function(data)
    local jobs = data.jobs or data
    local options = {
        { title = 'Normale Jobs - direkt annehmen', icon = 'briefcase', iconColor = '#c9a227',
          description = 'Polizei, Rettungsdienst, Feuerwehr, Gericht, Makler und Presse sind Fraktionen: Beitritt nur per /fraktion (Bewerbung/Einladung).',
          onSelect = function() ExecuteCommand('fraktion') end },
    }
    if data.currentJob and data.currentJob ~= 'arbeitslos' then
        options[#options + 1] = { title = 'Aktueller Job: ' .. data.currentJob,
            description = 'Kuendigen geht mit /kuendigen. Fraktionsmitglieder muessen erst austreten.',
            onSelect = function() ExecuteCommand('kuendigen') end }
    end
    for _, j in ipairs(jobs) do
        local task = j.task_label and (' | Aufgabe: ' .. j.task_label
            .. (tonumber(j.task_reward) > 0 and (' +' .. euro(j.task_reward)) or '')) or ''
        options[#options + 1] = {
            title = j.label .. (data.currentJob == j.name and ' [aktiv]' or ''),
            description = (j.description or '') .. ' | Gehalt ' .. salaryText(j) .. task,
            onSelect = function() TriggerServerEvent('eisenach_jobs:take', j.name) end,
        }
    end
    lib.registerContext({ id = 'jobcenter', title = 'Jobcenter Eisenach/Gotha', options = options })
    lib.showContext('jobcenter')
end)

-- Fraktionen: Uebersicht, Bewerbung, Einladungen, Leitung entscheidet
RegisterNetEvent('eisenach_jobs:fraktionMenu', function(data)
    local options = {
        { title = 'Staatliche Fraktionen - nur per Bewerbung/Einladung', icon = 'shield-halved', iconColor = '#c9a227',
          description = 'Diese Jobs gibt es nicht im Jobcenter. Bewerbung schreiben, Leitung entscheidet. Normale Jobs: /jobcenter.' },
    }
    if data.currentJob and data.currentJob ~= 'arbeitslos' then
        options[#options + 1] = { title = 'Dein Job: ' .. data.currentJob .. ' (Rangstufe ' .. data.currentGrade .. ')',
            description = data.boss and 'Du bist Leitung: Bewerbungen unten entscheiden, Spieler einladen.'
                or 'Dienst mit /dienst, austreten mit /kuendigen.' }
    end
    for _, invite in ipairs(data.invites or {}) do
        options[#options + 1] = {
            title = 'Einladung: ' .. invite.label, icon = 'envelope-open-text', iconColor = '#57c46a',
            description = 'Von ' .. (invite.inviter_name or 'Leitung') .. ' - antippen zum Annehmen/Ablehnen',
            onSelect = function()
                lib.registerContext({ id = 'fraktion_invite_' .. invite.id,
                    title = 'Einladung ' .. invite.label,
                    options = {
                        { title = 'Annehmen', description = 'Du startest im niedrigsten Rang.',
                          onSelect = function() TriggerServerEvent('eisenach_jobs:fraktionInviteDecide', invite.id, true) end },
                        { title = 'Ablehnen',
                          onSelect = function() TriggerServerEvent('eisenach_jobs:fraktionInviteDecide', invite.id, false) end },
                    } })
                lib.showContext('fraktion_invite_' .. invite.id)
            end,
        }
    end
    if data.boss then
        options[#options + 1] = {
            title = 'Leitung: Spieler einladen', icon = 'user-plus', iconColor = '#57c46a',
            description = 'Spieler-ID eingeben, Einladung geht direkt an den Spieler.',
            onSelect = function()
                local input = lib.inputDialog('In Fraktion einladen', {
                    { type = 'number', label = 'Spieler-ID', required = true },
                })
                if input and input[1] then TriggerServerEvent('eisenach_jobs:fraktionInvite', tonumber(input[1])) end
            end,
        }
        options[#options + 1] = { title = 'Leitung: offene Bewerbungen (' .. #(data.pending or {}) .. ')' }
        for _, app in ipairs(data.pending or {}) do
            options[#options + 1] = {
                title = '#' .. app.id .. ' ' .. app.applicant_name,
                description = app.message,
                onSelect = function()
                    lib.registerContext({ id = 'fraktion_app_' .. app.id,
                        title = 'Bewerbung #' .. app.id .. ' ' .. app.applicant_name,
                        options = {
                            { title = 'Bewerbung lesen', description = app.message },
                            { title = 'Annehmen', description = 'Start im niedrigsten Rang.',
                              onSelect = function() TriggerServerEvent('eisenach_jobs:fraktionDecide', app.id, true) end },
                            { title = 'Ablehnen',
                              onSelect = function() TriggerServerEvent('eisenach_jobs:fraktionDecide', app.id, false) end },
                        } })
                    lib.showContext('fraktion_app_' .. app.id)
                end,
            }
        end
    end
    options[#options + 1] = { title = 'Fraktionen - bewerben' }
    for _, f in ipairs(data.factions or {}) do
        options[#options + 1] = {
            title = f.label .. (data.currentJob == f.name and ' [deine Fraktion]' or ''),
            description = (f.description or '') .. ' | Gehalt ' .. salaryText(f)
                .. ' | Mitglieder: ' .. (f.members or 0),
            onSelect = function()
                if data.currentJob == f.name then notify('Du bist schon in dieser Fraktion.') return end
                local input = lib.inputDialog('Bewerbung: ' .. f.label, {
                    { type = 'textarea', label = 'Warum willst du in diese Fraktion?',
                      description = 'Mindestens ' .. data.minChars .. ' Zeichen. Die Leitung liest deine Bewerbung.',
                      required = true, max = data.maxChars },
                })
                if input and input[1] then TriggerServerEvent('eisenach_jobs:fraktionApply', f.name, input[1]) end
            end,
        }
    end
    if #(data.applications or {}) > 0 then
        options[#options + 1] = { title = 'Deine Bewerbungen' }
        for _, app in ipairs(data.applications) do
            options[#options + 1] = {
                title = app.label .. ': ' .. app.status,
                description = app.message .. (app.status == 'offen' and ' | Antippen = zurueckziehen' or ''),
                onSelect = function()
                    if app.status == 'offen' then TriggerServerEvent('eisenach_jobs:fraktionWithdraw', app.id) end
                end,
            }
        end
    end
    if #(data.history or {}) > 0 then
        options[#options + 1] = { title = 'Dein Fraktions-Verlauf' }
        for _, h in ipairs(data.history) do
            options[#options + 1] = { title = (h.label or h.job) .. ': ' .. h.action,
                description = h.note or '' }
        end
    end
    lib.registerContext({ id = 'fraktionen', title = 'Fraktionen Eisenach', options = options })
    lib.showContext('fraktionen')
end)

RegisterNetEvent('eisenach_jobs:heal', function() SetEntityHealth(PlayerPedId(), 200) notify('Du wurdest behandelt.', 'success') end)


-- Opel-Werk: Produktions-Menue, Stationen, Auslieferungsfahrt
RegisterNetEvent('eisenach_jobs:waypoint', function(x, y, label)
    SetNewWaypoint(x, y)
    notify('Naechste Station: ' .. (label or 'Opel-Werk'))
end)
RegisterNetEvent('eisenach_jobs:opelMenu', function(data)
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
                    TriggerServerEvent('eisenach_jobs:stationStart', st.key)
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
RegisterNetEvent('eisenach_jobs:stationWork', function(st, finishedModel)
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
                    TriggerServerEvent('eisenach_jobs:stationDone', st.key, true)
                    Wait(1500)
                    if DoesEntityExist(doneVeh) then DeleteVehicle(doneVeh) end
                    return
                end
            end
            if deliveryVehicle then
                notify('Auslieferung abgebrochen. Mit /opel neu starten.', 'warning')
                if DoesEntityExist(deliveryVehicle) then DeleteVehicle(deliveryVehicle) end
                deliveryVehicle = nil
                TriggerServerEvent('eisenach_jobs:stationDone', st.key, false)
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
    TriggerServerEvent('eisenach_jobs:stationDone', st.key, false)
    if not ok then notify('Abgebrochen.', 'warning') end
end)
