-- Eisenach RP v28 Ordnungsamt Plus Client: Menues dunkelblau-schwarz/orange.
local function context(id, title, options)
    lib.registerContext({ id = id, title = title, options = options })
    lib.showContext(id)
end
local function run(cmd)
    return function() ExecuteCommand(cmd) end
end

RegisterNetEvent('ordnungsamt_plus:menu', function(data)
    data = data or {}
    local options = {
        { title = ('Ordnungsamt: %s'):format(data.place or 'Eisenach / Gotha'),
          description = data.near and 'Du bist am Ordnungsamt. Material hier abholen.'
              or 'Verstoss ueberall melden, Pruefung nur durch Ordnungsamt-Spieler im Dienst.',
          icon = 'fa-solid fa-scale-balanced' },
        { title = 'Ordnungsmeldung stellen',
          description = 'Falschparken, Laerm, Muell, Markt, Hund, Baustelle: /ordnungmeldung ART TEXT',
          icon = 'fa-solid fa-phone', onSelect = run('ordnungmeldung') },
        { title = 'Meine Ordnungsmeldungen', description = 'Offene und erledigte Meldungen',
          icon = 'fa-solid fa-list', onSelect = run('meineordnung') },
        { title = 'Ordnungsamt Queue (Fraktion)', description = 'Nur Ordnungsamt im Dienst: annehmen/pruefen',
          icon = 'fa-solid fa-triangle-exclamation', onSelect = run('ordnungqueue') },
        { title = 'Ordnungsmaterial abholen', description = 'Nur Ordnungsamt im Dienst am Ordnungsamt',
          icon = 'fa-solid fa-clipboard-list', onSelect = run('ordnungmaterial') },
        { title = 'Ordnungsamt-Bilanz', description = 'Meldungen, Pruefungen und Konto',
          icon = 'fa-solid fa-chart-simple', onSelect = run('ordnungbilanz') },
        { title = 'Fraktion / Bewerbung', description = 'Ordnungsamt nur per /fraktion, kein Jobcenter',
          icon = 'fa-solid fa-users', onSelect = run('fraktion') },
        { title = 'Hauptmenue (F1)', description = 'Alle Funktionen mit Suche und Favoriten',
          icon = 'fa-solid fa-bars', onSelect = run('menues') },
    }
    context('eisenach_ordnung', 'Ordnungsamt Eisenach RP', options)
end)

RegisterNetEvent('ordnungsamt_plus:requests', function(rows)
    local options = {}
    for _, r in ipairs(rows or {}) do
        options[#options + 1] = {
            title = ('Meldung %s: %s (%s)'):format(r.id or '?', r.label or r.report_type or '?', r.status or '?'),
            description = ('%s | Verwarnungsgeld %s Euro Spielgeld'):format(r.description or '', r.fine or 0),
            icon = 'fa-solid fa-scale-balanced',
            onSelect = run('ordnungbilanz'),
        }
    end
    if #options == 0 then
        options[1] = { title = 'Keine Ordnungsmeldung',
            description = 'Stellen mit /ordnungmeldung falschparken TEXT',
            icon = 'fa-solid fa-plus', onSelect = run('ordnungmeldung') }
    end
    context('eisenach_ordnung_meldungn', 'Meine Ordnungsmeldungen', options)
end)

RegisterNetEvent('ordnungsamt_plus:queue', function(rows)
    local options = {}
    for _, r in ipairs(rows or {}) do
        options[#options + 1] = {
            title = ('Meldung %s: %s (%s)'):format(r.id or '?', r.label or r.report_type or '?', r.status or '?'),
            description = ('%s | Melder %s | Annehmen: /ordnungannehmen %s, Pruefen vor Ort: /ordnungerledigen %s')
                :format(r.description or '', r.reporter_name or '?', r.id or '', r.id or ''),
            icon = 'fa-solid fa-triangle-exclamation',
            onSelect = run('ordnungannehmen ' .. (r.id or '')),
        }
    end
    if #options == 0 then
        options[1] = { title = 'Keine offene Meldung',
            description = 'Keine Verstoesse in Eisenach und Gotha gemeldet.',
            icon = 'fa-solid fa-circle-check' }
    end
    context('eisenach_ordnung_queue', 'Ordnungsamt Meldungen', options)
end)
