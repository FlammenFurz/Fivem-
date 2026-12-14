-- Eisenach RP v23 Gesundheit Plus Client: Menues dunkelblau-schwarz/orange.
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
          description = data.near and 'Du bist vor Ort, Untersuchung/Impfung/Blutspende moeglich.'
              or 'Untersuchung, Impfung und Blutspende nur am Klinikum oder in der Apotheke.',
          icon = 'fa-solid fa-heart-pulse' },
        { title = 'Arzttermin buchen', description = 'Leistung waehlen, Termin aus SQL',
          icon = 'fa-solid fa-calendar-check', onSelect = run('arzttermin') },
        { title = 'Meine Termine', description = 'Offene Termine ansehen und absagen',
          icon = 'fa-solid fa-calendar-days', onSelect = run('meinetermine') },
        { title = 'Untersuchung', description = 'Vorsorge am Klinikum, Gebuehr nur Spielgeld',
          icon = 'fa-solid fa-stethoscope', onSelect = run('untersuchung') },
        { title = 'Impfung', description = 'Impfung am Klinikum, Eintrag im Impfpass',
          icon = 'fa-solid fa-syringe', onSelect = run('impfung') },
        { title = 'Impfpass', description = 'Meine Impfungen ansehen',
          icon = 'fa-solid fa-id-card', onSelect = run('impfpass') },
        { title = 'Blutspende', description = 'Spenden mit Pause, Aufwandsentschaedigung Spielgeld',
          icon = 'fa-solid fa-droplet', onSelect = run('blutspende') },
        { title = 'Rezept', description = 'Rezept nach Untersuchung, Gueltigkeit aus SQL',
          icon = 'fa-solid fa-prescription', onSelect = run('rezept') },
        { title = 'Apotheke', description = 'Medikament mit gueltigem Rezept kaufen',
          icon = 'fa-solid fa-pills', onSelect = run('apotheke') },
        { title = 'Krankmeldung', description = 'Fuer den Job, nur am Klinikum',
          icon = 'fa-solid fa-file-medical', onSelect = run('krankmeldung') },
        { title = 'Gesundheitsakte', description = 'Meine Eintraege, zeigen: /gesundheitsakte ID',
          icon = 'fa-solid fa-folder-open', onSelect = run('gesundheitsakte') },
        { title = 'Hauptmenue (F1)', description = 'Alle Funktionen mit Suche und Favoriten',
          icon = 'fa-solid fa-bars', onSelect = run('menues') },
    }
    context('eisenach_gesundheit', 'Gesundheit Eisenach RP', options)
end)

RegisterNetEvent('gesundheit_plus:services', function(rows)
    local options = {}
    for _, r in ipairs(rows or {}) do
        options[#options + 1] = {
            title = ('%s - %s Euro'):format(r.label or '?', r.fee or 0),
            description = ('%s | %s | Termin: /arzttermin %s')
                :format(r.description or '', r.place_label or '', r.service_key or ''),
            icon = 'fa-solid fa-heart-pulse',
            onSelect = run('arzttermin ' .. (r.service_key or '')),
        }
    end
    if #options == 0 then
        options[1] = { title = 'Keine Leistungen', description = 'Bitte spaeter erneut versuchen.',
            icon = 'fa-solid fa-heart-pulse' }
    end
    context('eisenach_leistungen', 'Arztleistungen Eisenach RP', options)
end)

RegisterNetEvent('gesundheit_plus:appointments', function(rows)
    local options = {}
    for _, r in ipairs(rows or {}) do
        options[#options + 1] = {
            title = ('%s: %s'):format(r.label or '?', r.status_label or r.status or '?'),
            description = ('Termin %s | %s | Absagen: /terminabsagen %s')
                :format(r.appointment_at or '-', r.place_label or '', r.id or ''),
            icon = 'fa-solid fa-calendar-check',
            onSelect = run('terminabsagen ' .. (r.id or '')),
        }
    end
    if #options == 0 then
        options[1] = { title = 'Kein offener Termin', description = 'Termin buchen mit /arzttermin',
            icon = 'fa-solid fa-calendar-check', onSelect = run('arzttermin') }
    end
    options[#options + 1] = { title = 'Gesundheit-Menue', description = 'Zurueck zur Uebersicht',
        icon = 'fa-solid fa-heart-pulse', onSelect = run('gesundheit') }
    context('eisenach_termine', 'Meine Arzttermine', options)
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
            description = 'Untersuchung mit /untersuchung am Klinikum',
            icon = 'fa-solid fa-folder-open', onSelect = run('gesundheit') }
    end
    context('eisenach_gesundheitsakte',
        ('Gesundheitsakte von %s'):format(data.name or 'dir'), options)
end)
