-- Eisenach RP v26 Bauhof Plus Client: Menues dunkelblau-schwarz/orange.
local function context(id, title, options)
    lib.registerContext({ id = id, title = title, options = options })
    lib.showContext(id)
end
local function run(cmd)
    return function() ExecuteCommand(cmd) end
end

RegisterNetEvent('bauhof_plus:menu', function(data)
    data = data or {}
    local options = {
        { title = ('Bauhof: %s'):format(data.place or 'Eisenach / Gotha'),
          description = data.near and 'Du bist am Bauhof. Material hier abholen.'
              or 'Material nur am Bauhof Eisenach/Gotha, Meldungen ueberall.',
          icon = 'fa-solid fa-road' },
        { title = 'Strassenschaden melden',
          description = 'Schlagloch, Laterne, Graffiti, Spielplatz: /strassenschaden ART TEXT',
          icon = 'fa-solid fa-triangle-exclamation', onSelect = run('strassenschaden') },
        { title = 'Meine Meldungen', description = 'Offene und erledigte Bauhof-Meldungen',
          icon = 'fa-solid fa-list', onSelect = run('meinebauhofmeldungen') },
        { title = 'Material abholen', description = 'Nur Bauhof im Dienst am Bauhof',
          icon = 'fa-solid fa-boxes-stacked', onSelect = run('bauhofmaterial') },
        { title = 'Bauhof Queue (Job)', description = 'Nur Bauhof im Dienst: annehmen/reparieren',
          icon = 'fa-solid fa-screwdriver-wrench', onSelect = run('bauhofqueue') },
        { title = 'Winterdienst', description = 'Nur Bauhof im Dienst: Streuen/Raeumen am Ort',
          icon = 'fa-solid fa-snowflake', onSelect = run('winterdienst') },
        { title = 'Bauhof-Bilanz', description = 'Meldungen, Reparaturen und Konto',
          icon = 'fa-solid fa-chart-simple', onSelect = run('bauhofbilanz') },
        { title = 'Hauptmenue (F1)', description = 'Alle Funktionen mit Suche und Favoriten',
          icon = 'fa-solid fa-bars', onSelect = run('menues') },
    }
    context('eisenach_bauhof', 'Bauhof Eisenach RP', options)
end)

RegisterNetEvent('bauhof_plus:reports', function(rows)
    local options = {}
    for _, r in ipairs(rows or {}) do
        options[#options + 1] = {
            title = ('Meldung %s: %s (%s)'):format(r.id or '?', r.label or r.report_type or '?',
                r.status or '?'),
            description = ('%s | Belohnung %s Euro Spielgeld'):format(
                r.description or '', r.reward or 0),
            icon = 'fa-solid fa-road',
            onSelect = run('bauhofbilanz'),
        }
    end
    if #options == 0 then
        options[1] = { title = 'Keine Meldung',
            description = 'Melden mit /strassenschaden schlagloch TEXT',
            icon = 'fa-solid fa-plus', onSelect = run('strassenschaden') }
    end
    context('eisenach_bauhof_meldungen', 'Meine Bauhof-Meldungen', options)
end)

RegisterNetEvent('bauhof_plus:queue', function(rows)
    local options = {}
    for _, r in ipairs(rows or {}) do
        options[#options + 1] = {
            title = ('Meldung %s: %s (%s)'):format(r.id or '?', r.label or r.report_type or '?',
                r.status or '?'),
            description = ('%s | Melder %s | Annehmen: /bauhofannehmen %s, Reparieren vor Ort: /bauhofreparieren %s')
                :format(r.description or '', r.reporter_name or '?', r.id or '', r.id or ''),
            icon = 'fa-solid fa-screwdriver-wrench',
            onSelect = run('bauhofannehmen ' .. (r.id or '')),
        }
    end
    if #options == 0 then
        options[1] = { title = 'Keine offene Meldung',
            description = 'Strassen in Eisenach und Gotha sind in Ordnung.',
            icon = 'fa-solid fa-circle-check' }
    end
    context('eisenach_bauhof_queue', 'Bauhof Meldungen', options)
end)
