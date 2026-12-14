-- Eisenach RP v22 Bildung Plus Client: Menues dunkelblau-schwarz/orange.
local function context(id, title, options)
    lib.registerContext({ id = id, title = title, options = options })
    lib.showContext(id)
end
local function run(cmd)
    return function() ExecuteCommand(cmd) end
end

RegisterNetEvent('bildung_plus:menu', function(data)
    data = data or {}
    local options = {
        { title = ('Bildung: %s'):format(data.place or 'Volkshochschule Eisenach / Gotha'),
          description = data.near and 'Du bist am Kursort, Lektion und Pruefung moeglich.'
              or 'Lektion/Pruefung nur an der Volkshochschule Eisenach oder Gotha.',
          icon = 'fa-solid fa-graduation-cap' },
        { title = 'Kurse ansehen / einschreiben', description = 'Kurse mit Gebuehr nur Spielgeld',
          icon = 'fa-solid fa-book-open', onSelect = run('kurse') },
        { title = 'Meine Kurse', description = 'Fortschritt und naechste Lektion',
          icon = 'fa-solid fa-list-check', onSelect = run('meinekurse') },
        { title = 'Lektion machen', description = 'Naechste Lektion am Kursort',
          icon = 'fa-solid fa-chalkboard-user', onSelect = run('lektion') },
        { title = 'Pruefung ablegen', description = 'Nach allen Lektionen, Zertifikat bei Bestehen',
          icon = 'fa-solid fa-file-circle-check', onSelect = run('kurspruefung') },
        { title = 'Meine Zertifikate', description = 'Abgeschlossene Kurse ansehen',
          icon = 'fa-solid fa-certificate', onSelect = run('zertifikate') },
        { title = 'Zertifikat zeigen', description = 'Spieler in der Naehe: /zertifikatzeigen ID',
          icon = 'fa-solid fa-eye', onSelect = run('zertifikatzeigen') },
        { title = 'Hauptmenue (F1)', description = 'Alle Funktionen mit Suche und Favoriten',
          icon = 'fa-solid fa-bars', onSelect = run('menues') },
    }
    context('eisenach_bildung', 'Bildung Eisenach RP', options)
end)

RegisterNetEvent('bildung_plus:courses', function(rows)
    local options = {}
    for _, r in ipairs(rows or {}) do
        options[#options + 1] = {
            title = ('%s - %s Euro'):format(r.label or '?', r.fee or 0),
            description = ('%s | %s Lektionen | %s | Einschreiben: /kurseinschreiben %s')
                :format(r.description or '', r.lessons or '?', r.place_label or '', r.course_key or ''),
            icon = 'fa-solid fa-book',
            onSelect = run('kurseinschreiben ' .. (r.course_key or '')),
        }
    end
    if #options == 0 then
        options[1] = { title = 'Keine Kurse', description = 'Bitte spaeter erneut versuchen.',
            icon = 'fa-solid fa-book' }
    end
    context('eisenach_kurse', 'Kurse Eisenach RP', options)
end)

RegisterNetEvent('bildung_plus:mine', function(rows)
    local options = {}
    for _, r in ipairs(rows or {}) do
        options[#options + 1] = {
            title = ('%s: %s/%s Lektionen'):format(r.label or '?', r.lessons_done or 0, r.lessons or '?'),
            description = ('Status %s | Pruefungen %s | Weiter: /lektion %s')
                :format(r.status_label or r.status or '?', r.exam_attempts or 0, r.course_key or ''),
            icon = 'fa-solid fa-graduation-cap',
            onSelect = run('lektion ' .. (r.course_key or '')),
        }
    end
    if #options == 0 then
        options[1] = { title = 'Noch kein Kurs', description = 'Kurse ansehen mit /kurse',
            icon = 'fa-solid fa-book-open', onSelect = run('kurse') }
    end
    options[#options + 1] = { title = 'Bildung-Menue', description = 'Zurueck zur Uebersicht',
        icon = 'fa-solid fa-graduation-cap', onSelect = run('bildung') }
    context('eisenach_meinekurse', 'Meine Kurse', options)
end)

RegisterNetEvent('bildung_plus:certificates', function(data)
    data = data or {}
    local options = {}
    for _, r in ipairs(data.certificates or {}) do
        options[#options + 1] = {
            title = ('%s: Note %s'):format(r.label or '?', r.grade or '-'),
            description = ('Nr. %s | ausgestellt %s'):format(r.certificate_number or '-', r.issued_at or '-'),
            icon = 'fa-solid fa-certificate',
        }
    end
    if #options == 0 then
        options[1] = { title = 'Noch keine Zertifikate',
            description = 'Kurs machen mit /kurse, Pruefung mit /kurspruefung',
            icon = 'fa-solid fa-certificate', onSelect = run('kurse') }
    end
    context('eisenach_zertifikate',
        ('Zertifikate von %s'):format(data.name or 'dir'), options)
end)
