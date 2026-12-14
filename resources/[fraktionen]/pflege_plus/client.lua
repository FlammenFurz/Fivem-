-- Eisenach RP v27 Pflege Plus Client: Menues dunkelblau-schwarz/orange.
local function context(id, title, options)
    lib.registerContext({ id = id, title = title, options = options })
    lib.showContext(id)
end
local function run(cmd)
    return function() ExecuteCommand(cmd) end
end

RegisterNetEvent('pflege_plus:menu', function(data)
    data = data or {}
    local options = {
        { title = ('Pflege: %s'):format(data.place or 'Eisenach / Gotha'),
          description = data.near and 'Du bist am Seniorenheim. Material hier abholen.'
              or 'Anfrage ueberall stellen, Betreuung nur durch Pflege-Spieler im Dienst.',
          icon = 'fa-solid fa-hand-holding-heart' },
        { title = 'Pflegeanfrage stellen',
          description = 'Betreuung, Einkaufshilfe, Begleitung, Hausbesuch: /pflegeanfrage ART TEXT',
          icon = 'fa-solid fa-phone', onSelect = run('pflegeanfrage') },
        { title = 'Meine Pflegeanfragen', description = 'Offene und erledigte Anfragen',
          icon = 'fa-solid fa-list', onSelect = run('meinepflege') },
        { title = 'Pflege Queue (Fraktion)', description = 'Nur Pflege im Dienst: annehmen/betreuen',
          icon = 'fa-solid fa-heart-pulse', onSelect = run('pflegequeue') },
        { title = 'Pflegematerial abholen', description = 'Nur Pflege im Dienst am Seniorenheim',
          icon = 'fa-solid fa-kit-medical', onSelect = run('pflegematerial') },
        { title = 'Pflege-Bilanz', description = 'Anfragen, Betreuungen und Konto',
          icon = 'fa-solid fa-chart-simple', onSelect = run('pflegebilanz') },
        { title = 'Fraktion / Bewerbung', description = 'Pflege nur per /fraktion, kein Jobcenter',
          icon = 'fa-solid fa-users', onSelect = run('fraktion') },
        { title = 'Hauptmenue (F1)', description = 'Alle Funktionen mit Suche und Favoriten',
          icon = 'fa-solid fa-bars', onSelect = run('menues') },
    }
    context('eisenach_pflege', 'Pflege Eisenach RP', options)
end)

RegisterNetEvent('pflege_plus:requests', function(rows)
    local options = {}
    for _, r in ipairs(rows or {}) do
        options[#options + 1] = {
            title = ('Anfrage %s: %s (%s)'):format(r.id or '?', r.label or r.service_type or '?', r.status or '?'),
            description = ('%s | Gebuehr %s Euro Spielgeld'):format(r.description or '', r.fee or 0),
            icon = 'fa-solid fa-hand-holding-heart',
            onSelect = run('pflegebilanz'),
        }
    end
    if #options == 0 then
        options[1] = { title = 'Keine Pflegeanfrage',
            description = 'Stellen mit /pflegeanfrage betreuung TEXT',
            icon = 'fa-solid fa-plus', onSelect = run('pflegeanfrage') }
    end
    context('eisenach_pflege_anfragen', 'Meine Pflegeanfragen', options)
end)

RegisterNetEvent('pflege_plus:queue', function(rows)
    local options = {}
    for _, r in ipairs(rows or {}) do
        options[#options + 1] = {
            title = ('Anfrage %s: %s (%s)'):format(r.id or '?', r.label or r.service_type or '?', r.status or '?'),
            description = ('%s | Buerger %s | Annehmen: /pflegeannehmen %s, Betreuen vor Ort: /pflegeerledigen %s')
                :format(r.description or '', r.requester_name or '?', r.id or '', r.id or ''),
            icon = 'fa-solid fa-heart-pulse',
            onSelect = run('pflegeannehmen ' .. (r.id or '')),
        }
    end
    if #options == 0 then
        options[1] = { title = 'Keine offene Anfrage',
            description = 'Alle Senioren in Eisenach und Gotha sind versorgt.',
            icon = 'fa-solid fa-circle-check' }
    end
    context('eisenach_pflege_queue', 'Pflege Anfragen', options)
end)
