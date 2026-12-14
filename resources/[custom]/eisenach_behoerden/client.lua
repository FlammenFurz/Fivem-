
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

local callUiState = nil
RegisterNetEvent('eisenach_behoerden:ring', function(fromName, number, callId, cityInfo)
    callUiState = 'ringing'
    local where = cityInfo and (' aus ' .. cityInfo) or ''
    lib.showTextUI('[Handy] Eingehender Anruf ' .. number .. ' von ' .. fromName .. where .. '  |  /annehmen  /ablehnen')
    notify('Eingehender Anruf (' .. number .. ') von ' .. fromName .. where .. ' - /annehmen oder /ablehnen', 'warning')
    CreateThread(function()
        while callUiState == 'ringing' do
            PlaySoundFrontend(-1, 'PHONE_RING', 'Phone_SoundSet_Default', true)
            Wait(3000)
        end
    end)
end)
RegisterNetEvent('eisenach_behoerden:callState', function(msg, state)
    notify(msg)
    if state == 'connected' then
        callUiState = 'connected'
        lib.showTextUI('[Handy] Verbunden - Voice-Chat aktiv  |  /auflegen')
    elseif state == 'ended' then
        callUiState = nil
        lib.hideTextUI()
    end
end)
RegisterNetEvent('eisenach_behoerden:waypoint', function(x, y) SetNewWaypoint(x, y) notify('Wegpunkt zum Einsatz gesetzt.') end)


-- MDT-Menue (Polizei/Rettung/Feuerwehr)
RegisterNetEvent('eisenach_behoerden:mdtMenu', function(reports, warrants, flags)
    local options = {
        { title = 'Buerger suchen', onSelect = function()
            local input = lib.inputDialog('MDT Buerger', { { type = 'input', label = 'Name', required = true } })
            if input and input[1] then TriggerServerEvent('eisenach_behoerden:mdtSearch', 'buerger', input[1]) end
        end },
        { title = 'Fahrzeug suchen', onSelect = function()
            local input = lib.inputDialog('MDT Fahrzeug', { { type = 'input', label = 'Kennzeichen', required = true } })
            if input and input[1] then TriggerServerEvent('eisenach_behoerden:mdtSearch', 'fahrzeug', input[1]) end
        end },
        { title = 'Neuer Bericht', onSelect = function()
            local input = lib.inputDialog('MDT Bericht', {
                { type = 'input', label = 'Titel', required = true, max = 191 },
                { type = 'textarea', label = 'Text', required = true },
                { type = 'number', label = 'Prioritaet 1-3', default = 2, min = 1, max = 3 },
                { type = 'input', label = 'Kennzeichen (optional)', required = false },
            })
            if input and input[1] then
                TriggerServerEvent('eisenach_behoerden:mdtReport', input[1], input[2], input[3], input[4])
            end
        end },
        { title = 'Aktive Haftbefehle: ' .. #warrants },
    }
    for _, w in ipairs(warrants) do
        options[#options + 1] = { title = (w.firstname or '?') .. ' ' .. (w.lastname or ''),
            description = w.reason }
    end
    options[#options + 1] = { title = 'Fahrzeug-Fahndungen: ' .. #flags }
    for _, f in ipairs(flags) do
        options[#options + 1] = { title = f.plate .. ' - ' .. f.flag, description = f.reason }
    end
    options[#options + 1] = { title = 'Berichte: ' .. #reports }
    for _, r in ipairs(reports) do
        options[#options + 1] = {
            title = '#' .. r.id .. ' [P' .. r.priority .. '/' .. r.status .. '] ' .. r.title,
            description = tostring(r.created_at) .. (r.plate and (' | ' .. r.plate) or ''),
            onSelect = function()
                local sub = {}
                for _, status in ipairs({ 'offen', 'in_bearbeitung', 'geschlossen' }) do
                    sub[#sub + 1] = { title = 'Status: ' .. status, onSelect = function()
                        TriggerServerEvent('eisenach_behoerden:mdtReportStatus', r.id, status)
                    end }
                end
                lib.registerContext({ id = 'mdt_bericht', title = 'Bericht #' .. r.id, options = sub })
                lib.showContext('mdt_bericht')
            end,
        }
    end
    lib.registerContext({ id = 'mdt', title = 'MDT Eisenach', options = options })
    lib.showContext('mdt')
end)
RegisterNetEvent('eisenach_behoerden:mdtCitizens', function(rows)
    local options = {}
    for _, r in ipairs(rows) do
        local desc = r.job .. ' | Tel ' .. (r.phone or '-') .. ' | Haftbefehle ' .. r.warrants
            .. ' | offene Bussgelder ' .. r.fines
        local sub = { { title = desc } }
        for _, v in ipairs(r.vehicles or {}) do
            sub[#sub + 1] = { title = 'Fahrzeug ' .. v.plate, description = v.model .. ' | ' .. v.state }
        end
        for _, n in ipairs(r.notes or {}) do
            sub[#sub + 1] = { title = 'Notiz', description = n.note }
        end
        options[#options + 1] = {
            title = r.firstname .. ' ' .. r.lastname, description = desc,
            onSelect = function()
                lib.registerContext({ id = 'mdt_akte', title = 'Akte ' .. r.firstname .. ' ' .. r.lastname, options = sub })
                lib.showContext('mdt_akte')
            end,
        }
    end
    if #options == 0 then options[1] = { title = 'Keine Treffer' } end
    lib.registerContext({ id = 'mdt_buerger', title = 'MDT Buerger', options = options })
    lib.showContext('mdt_buerger')
end)
RegisterNetEvent('eisenach_behoerden:mdtVehicle', function(veh, flags)
    local options = {}
    if veh then
        options[#options + 1] = { title = veh.plate .. ' ' .. veh.model,
            description = 'Halter: ' .. (veh.firstname or '?') .. ' ' .. (veh.lastname or '')
                .. ' | Status ' .. veh.state .. ' | Garage ' .. veh.garage }
    else
        options[#options + 1] = { title = 'Kennzeichen nicht gefunden' }
    end
    for _, f in ipairs(flags or {}) do
        options[#options + 1] = { title = 'FAHNDUNG: ' .. f.flag, description = f.reason }
    end
    lib.registerContext({ id = 'mdt_fahrzeug', title = 'MDT Fahrzeug', options = options })
    lib.showContext('mdt_fahrzeug')
end)
