-- Eisenach RP v21 Buergeramt Plus Client: Menues dunkelblau-schwarz/orange.
local function context(id, title, options)
    lib.registerContext({ id = id, title = title, options = options })
    lib.showContext(id)
end
local function run(cmd)
    return function() ExecuteCommand(cmd) end
end

RegisterNetEvent('buergeramt_plus:menu', function(data)
    data = data or {}
    local options = {
        { title = ('Buergeramt: %s'):format(data.office or 'Rathaus Eisenach / Gotha'),
          description = data.near and 'Du bist am Buergeramt, Antrag und Abholung moeglich.'
              or 'Antrag/Abholung nur am Rathaus Eisenach oder Gotha.',
          icon = 'fa-solid fa-landmark' },
        { title = 'Meine Dokumente', description = 'Status, Nummer und Gueltigkeit ansehen',
          icon = 'fa-solid fa-id-card', onSelect = run('dokumente') },
        { title = 'Dokument beantragen', description = 'Art waehlen, Gebuehr nur Spielgeld',
          icon = 'fa-solid fa-file-circle-plus', onSelect = run('dokumentantrag') },
        { title = 'Dokument abholen', description = 'Fertige Dokumente am Buergeramt abholen',
          icon = 'fa-solid fa-hand-holding-hand', onSelect = run('dokumentabholen') },
        { title = 'Termin buchen / ansehen', description = 'Naechsten freien Termin sichern',
          icon = 'fa-solid fa-calendar-check', onSelect = run('buergertermin') },
        { title = 'Verlust melden', description = 'Dokument sperren und neu beantragen',
          icon = 'fa-solid fa-triangle-exclamation', onSelect = run('dokumentverlust') },
        { title = 'Dokument zeigen', description = 'Spieler in der Naehe: /dokumentzeigen ID',
          icon = 'fa-solid fa-eye', onSelect = run('dokumentzeigen') },
        { title = 'Notfallkontakt', description = 'Ansehen oder setzen: /notfallkontakt NAME TELEFON',
          icon = 'fa-solid fa-phone-volume', onSelect = run('notfallkontakt') },
        { title = 'Hauptmenue (F1)', description = 'Alle Funktionen mit Suche und Favoriten',
          icon = 'fa-solid fa-bars', onSelect = run('menues') },
    }
    context('eisenach_buergeramt', 'Buergeramt Eisenach RP', options)
end)

RegisterNetEvent('buergeramt_plus:documents', function(rows)
    local options = {}
    for _, r in ipairs(rows or {}) do
        options[#options + 1] = {
            title = ('%s: %s'):format(r.label or r.document_key or '?', r.status_label or r.status or '?'),
            description = ('Nr. %s | gueltig bis %s | bereit ab %s'):format(
                r.document_number or '-', r.valid_until or '-', r.ready_at or '-'),
            icon = 'fa-solid fa-id-card',
        }
    end
    if #options == 0 then
        options[1] = { title = 'Noch keine Dokumente',
            description = 'Beantragen am Rathaus mit /dokumentantrag',
            icon = 'fa-solid fa-file-circle-plus', onSelect = run('dokumentantrag') }
    end
    options[#options + 1] = { title = 'Buergeramt-Menue', description = 'Zurueck zur Uebersicht',
        icon = 'fa-solid fa-landmark', onSelect = run('buergeramt') }
    context('eisenach_dokumente', 'Meine Dokumente', options)
end)

RegisterNetEvent('buergeramt_plus:types', function(rows)
    local options = {}
    for _, r in ipairs(rows or {}) do
        options[#options + 1] = {
            title = ('%s - %s Euro'):format(r.label or '?', r.fee or 0),
            description = ('%s | Bearbeitung %s Min. | Gueltigkeit %s Jahre | Antrag: /dokumentantrag %s')
                :format(r.description or '', r.processing_minutes or '?', r.validity_years or '?', r.document_key or ''),
            icon = 'fa-solid fa-file-lines',
            onSelect = run('dokumentantrag ' .. (r.document_key or '')),
        }
    end
    if #options == 0 then
        options[1] = { title = 'Keine Dokumentarten', description = 'Bitte spaeter erneut versuchen.',
            icon = 'fa-solid fa-file' }
    end
    context('eisenach_dokumentarten', 'Dokument beantragen', options)
end)

RegisterNetEvent('buergeramt_plus:shown', function(data)
    data = data or {}
    local options = {}
    for _, r in ipairs(data.documents or {}) do
        options[#options + 1] = {
            title = ('%s: %s'):format(r.label or '?', r.status_label or r.status or '?'),
            description = ('Nr. %s | gueltig bis %s'):format(r.document_number or '-', r.valid_until or '-'),
            icon = 'fa-solid fa-id-card',
        }
    end
    if #options == 0 then
        options[1] = { title = 'Kein gueltiges Dokument', description = 'Keine Dokumente vorgelegt.',
            icon = 'fa-solid fa-circle-xmark' }
    end
    context('eisenach_dokument_gezeigt',
        ('Ausweis von %s'):format(data.name or 'Spieler'), options)
end)
