-- Eisenach RP v24 Gesundheit Plus Client: Patient + Rettungsdienst
-- Menues dunkelblau-schwarz/orange. Keine automatische Behandlung.
local function context(id, title, options)
    lib.registerContext({ id = id, title = title, options = options })
    lib.showContext(id)
end
local function run(cmd)
    return function() ExecuteCommand(cmd) end
end

RegisterNetEvent('gesundheit_plus:menu', function(data)
    data = data or {}
    local options = {
        { title = ('Gesundheit: %s'):format(data.place or 'Klinikum Eisenach / Gotha'),
          description = ('Rettungsdienst im Dienst: %s | Warteschlange: %s | Behandlung nur durch Spieler, kein NPC.')
              :format(data.medics or 0, data.queue or 0),
          icon = 'fa-solid fa-heart-pulse' },
        { title = 'Arzttermin anfragen', description = 'Anfrage an Rettungsdienst-Spieler senden',
          icon = 'fa-solid fa-calendar-check', onSelect = run('arzttermin') },
        { title = 'Meine Anfragen', description = 'Warteschlange und Status ansehen',
          icon = 'fa-solid fa-calendar-days', onSelect = run('meinetermine') },
        { title = 'Untersuchung anfragen', description = 'Rettungsdienst untersucht dich vor Ort',
          icon = 'fa-solid fa-stethoscope', onSelect = run('untersuchung') },
        { title = 'Impfung anfragen', description = 'Grippe, Tetanus, Corona oder Zecken',
          icon = 'fa-solid fa-syringe', onSelect = run('impfung') },
        { title = 'Blutspende anfragen', description = 'Rettungsdienst nimmt Spende ab',
          icon = 'fa-solid fa-droplet', onSelect = run('blutspende') },
        { title = 'Rezept anfragen', description = 'Nur Rettungsdienst stellt Rezept aus',
          icon = 'fa-solid fa-prescription', onSelect = run('rezept') },
        { title = 'Krankmeldung anfragen', description = 'Nur Rettungsdienst stellt sie aus',
          icon = 'fa-solid fa-file-medical', onSelect = run('krankmeldung') },
        { title = 'Apotheke', description = 'Medikament nur mit Rezept vom Rettungsdienst',
          icon = 'fa-solid fa-pills', onSelect = run('apotheke') },
        { title = 'Impfpass / Gesundheitsakte', description = 'Meine Eintraege ansehen',
          icon = 'fa-solid fa-folder-open', onSelect = run('gesundheitsakte') },
        { title = 'Notfall-Hinweis', description = 'Kein Rettungsdienst da? Notfall 112 per Handy/Leitstelle, keine Auto-Behandlung',
          icon = 'fa-solid fa-triangle-exclamation' },
    }
    if data.medic then
        options[#options + 1] = { title = 'Rettungsdienst: Warteschlange',
            description = 'Patienten annehmen und behandeln',
            icon = 'fa-solid fa-truck-medical', onSelect = run('rettungsqueue') }
        options[#options + 1] = { title = 'Rettungsdienst: Bilanz',
            description = 'Fraktionskonto und dein Anteil Spielgeld',
            icon = 'fa-solid fa-wallet', onSelect = run('rettungsbilanz') }
    end
    options[#options + 1] = { title = 'Hauptmenue (F1)',
        description = 'Alle Funktionen mit Suche und Favoriten',
        icon = 'fa-solid fa-bars', onSelect = run('menues') }
    context('eisenach_gesundheit', 'Gesundheit Eisenach RP', options)
end)

RegisterNetEvent('gesundheit_plus:services', function(rows)
    local options = {}
    for _, r in ipairs(rows or {}) do
        options[#options + 1] = {
            title = ('%s - %s Euro'):format(r.label or '?', r.fee or 0),
            description = ('%s | %s | Anfrage: /arzttermin %s')
                :format(r.description or '', r.place_label or '', r.service_key or ''),
            icon = 'fa-solid fa-heart-pulse',
            onSelect = run('arzttermin ' .. (r.service_key or '')),
        }
    end
    if #options == 0 then
        options[1] = { title = 'Keine Leistungen', description = 'Bitte spaeter erneut versuchen.',
            icon = 'fa-solid fa-heart-pulse' }
    end
    context('eisenach_leistungen', 'Termin anfragen Eisenach RP', options)
end)

RegisterNetEvent('gesundheit_plus:appointments', function(rows)
    local options = {}
    for _, r in ipairs(rows or {}) do
        options[#options + 1] = {
            title = ('#%s %s: %s'):format(r.id or '?', r.type_label or r.label or '?', r.status_label or '?'),
            description = ('%s | %s | Absagen: /terminabsagen %s')
                :format(r.medic_name and ('Rettungsdienst: ' .. r.medic_name) or 'Noch kein Rettungsdienst',
                    r.place_label or '', r.id or ''),
            icon = 'fa-solid fa-calendar-check',
            onSelect = run('terminabsagen ' .. (r.id or '')),
        }
    end
    if #options == 0 then
        options[1] = { title = 'Keine offene Anfrage', description = 'Anfrage stellen mit /gesundheit',
            icon = 'fa-solid fa-calendar-check', onSelect = run('gesundheit') }
    end
    context('eisenach_termine', 'Meine Gesundheits-Anfragen', options)
end)

RegisterNetEvent('gesundheit_plus:queue', function(rows)
    local options = {}
    for _, r in ipairs(rows or {}) do
        local accepted = r.status == 'angenommen'
        options[#options + 1] = {
            title = ('#%s %s: %s'):format(r.id or '?', r.patient_name or '?', r.type_label or '?'),
            description = accepted
                and ('Angenommen von dir | Behandeln: /behandeln %s | Zurueck: /patientablehnen %s')
                    :format(r.id or '', r.id or '')
                or ('Wartet | %s | Annehmen: /patientannehmen %s')
                    :format(r.note ~= '' and r.note or 'keine Notiz', r.id or ''),
            icon = 'fa-solid fa-truck-medical',
            onSelect = run((accepted and 'behandeln ' or 'patientannehmen ') .. (r.id or '')),
        }
    end
    if #options == 0 then
        options[1] = { title = 'Warteschlange leer', description = 'Keine Patienten-Anfragen offen',
            icon = 'fa-solid fa-truck-medical', onSelect = run('gesundheit') }
    end
    options[#options + 1] = { title = 'Rettungsdienst-Bilanz',
        description = 'Fraktionskonto und dein Anteil',
        icon = 'fa-solid fa-wallet', onSelect = run('rettungsbilanz') }
    context('eisenach_rettungsqueue', 'Rettungsdienst Warteschlange', options)
end)

RegisterNetEvent('gesundheit_plus:record', function(data)
    data = data or {}
    local options = {}
    for _, r in ipairs(data.records or {}) do
        options[#options + 1] = {
            title = ('%s: %s'):format(r.record_label or r.record_type or '?', r.detail or ''),
            description = ('%s | %s'):format(r.place_label or '-', r.created_at or '-'),
            icon = 'fa-solid fa-folder-open',
        }
    end
    if #options == 0 then
        options[1] = { title = 'Noch keine Eintraege',
            description = 'Untersuchung beim Rettungsdienst anfragen: /untersuchung',
            icon = 'fa-solid fa-folder-open', onSelect = run('gesundheit') }
    end
    context('eisenach_gesundheitsakte',
        ('Gesundheitsakte von %s'):format(data.name or 'dir'), options)
end)
