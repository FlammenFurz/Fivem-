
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
    while not exports.datenbank:IsClientReady() do Wait(100) end
    Config = exports.datenbank:GetClientConfig('jobcenter')
    for _, jc in ipairs(Config.JobCenters or { Config.JobCenter }) do
        blip(jc.x, jc.y, jc.z, 351, 2, jc.name or 'Jobcenter')
        point(jc.x, jc.y, jc.z, jc.name or 'Jobcenter', function() ExecuteCommand('jobcenter') end)
    end
    for _, st in ipairs(Config.OpelStations or {}) do
        point(st.x, st.y, st.z, 'Opel: ' .. st.label, function()
            TriggerServerEvent('opel:stationStart', st.key)
        end, 30.0)
    end
end)
local function euro(v) return string.format('%.0f Euro', tonumber(v) or 0) end
local function salaryText(j)
    if tonumber(j.salary_min) == tonumber(j.salary_max) then return euro(j.salary_min) .. '/Std.' end
    return euro(j.salary_min) .. ' - ' .. euro(j.salary_max) .. '/Std.'
end

-- Jobcenter: nur normale Jobs, direkt annehmbar (Fraktionen nur /fraktion)
RegisterNetEvent('jobcenter:menu', function(data)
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
            onSelect = function() TriggerServerEvent('jobcenter:take', j.name) end,
        }
    end
    lib.registerContext({ id = 'jobcenter', title = 'Jobcenter Eisenach/Gotha', options = options })
    lib.showContext('jobcenter')
end)

-- Fraktionen: Uebersicht, Bewerbung, Einladungen, Leitung entscheidet
RegisterNetEvent('jobcenter:fraktionMenu', function(data)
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
                          onSelect = function() TriggerServerEvent('jobcenter:fraktionInviteDecide', invite.id, true) end },
                        { title = 'Ablehnen',
                          onSelect = function() TriggerServerEvent('jobcenter:fraktionInviteDecide', invite.id, false) end },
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
                if input and input[1] then TriggerServerEvent('jobcenter:fraktionInvite', tonumber(input[1])) end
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
                              onSelect = function() TriggerServerEvent('jobcenter:fraktionDecide', app.id, true) end },
                            { title = 'Ablehnen',
                              onSelect = function() TriggerServerEvent('jobcenter:fraktionDecide', app.id, false) end },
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
                if input and input[1] then TriggerServerEvent('jobcenter:fraktionApply', f.name, input[1]) end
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
                    if app.status == 'offen' then TriggerServerEvent('jobcenter:fraktionWithdraw', app.id) end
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

-- Heilen-Client liegt in [fraktionen]/rettungsdienst

-- Opel-Client liegt in [jobs]/opel
