-- Eisenach RP v24 Umwelt Plus Client: Menues dunkelblau-schwarz/orange.
local function context(id, title, options)
    lib.registerContext({ id = id, title = title, options = options })
    lib.showContext(id)
end
local function run(cmd)
    return function() ExecuteCommand(cmd) end
end

RegisterNetEvent('umwelt_plus:menu', function(data)
    data = data or {}
    local options = {
        { title = ('Umwelt: %s'):format(data.place or 'Eisenach / Gotha'),
          description = data.near and 'Du bist an einer Umwelt-Station.'
              or 'Sammeln, Pfand und Recycling nur an den Stationen in Eisenach/Gotha.',
          icon = 'fa-solid fa-leaf' },
        { title = 'Sammeln', description = 'Pfandflaschen und Wertstoffe an Sammelstellen',
          icon = 'fa-solid fa-bottle-water', onSelect = run('sammeln') },
        { title = 'Pfandautomat', description = 'Pfandflaschen abgeben, Spielgeld erhalten',
          icon = 'fa-solid fa-coins', onSelect = run('pfand') },
        { title = 'Recyclinghof', description = 'Altglas, Altpapier, Altmetall, Elektroschrott verkaufen',
          icon = 'fa-solid fa-recycle', onSelect = run('recycling') },
        { title = 'Sperrmuell-Termin', description = 'Termin buchen, ansehen oder absagen',
          icon = 'fa-solid fa-couch', onSelect = run('sperrmuell') },
        { title = 'Stadtputz', description = 'Platz sauber machen, Belohnung Spielgeld',
          icon = 'fa-solid fa-broom', onSelect = run('stadtputz') },
        { title = 'Umweltbilanz', description = 'Gesammelt, recycelt und Umwelt-Punkte',
          icon = 'fa-solid fa-chart-simple', onSelect = run('umweltbilanz') },
        { title = 'Muell melden', description = 'Illegale Ablagerung melden: /muellmelden TEXT',
          icon = 'fa-solid fa-triangle-exclamation', onSelect = run('muellmelden') },
        { title = 'Hauptmenue (F1)', description = 'Alle Funktionen mit Suche und Favoriten',
          icon = 'fa-solid fa-bars', onSelect = run('menues') },
    }
    context('eisenach_umwelt', 'Umwelt Eisenach RP', options)
end)

RegisterNetEvent('umwelt_plus:bilanz', function(data)
    data = data or {}
    local options = {
        { title = ('Umwelt-Punkte: %s'):format(data.points or 0),
          description = ('Stufe: %s'):format(data.level or 'Umwelt-Neuling'),
          icon = 'fa-solid fa-leaf' },
        { title = ('Gesammelt: %s Stueck'):format(data.collected or 0),
          description = 'Pfandflaschen und Wertstoffe von Sammelstellen',
          icon = 'fa-solid fa-bottle-water', onSelect = run('sammeln') },
        { title = ('Pfand abgegeben: %s'):format(data.deposit or 0),
          description = 'Am Pfandautomat in Eisenach/Gotha',
          icon = 'fa-solid fa-coins', onSelect = run('pfand') },
        { title = ('Recycelt: %s Stueck'):format(data.recycled or 0),
          description = 'Am Recyclinghof verkauft',
          icon = 'fa-solid fa-recycle', onSelect = run('recycling') },
        { title = ('Stadtputz: %s mal'):format(data.cleanups or 0),
          description = 'Plaetze in Eisenach/Gotha sauber gemacht',
          icon = 'fa-solid fa-broom', onSelect = run('stadtputz') },
        { title = ('Verdient: %s Euro Spielgeld'):format(data.earned or 0),
          description = 'Nur Spielgeld, keine echte Auszahlung',
          icon = 'fa-solid fa-wallet' },
        { title = 'Umwelt-Menue', description = 'Zurueck zur Uebersicht',
          icon = 'fa-solid fa-leaf', onSelect = run('umwelt') },
    }
    context('eisenach_umweltbilanz', 'Umweltbilanz Eisenach RP', options)
end)

RegisterNetEvent('umwelt_plus:sperrmuell', function(rows)
    local options = {}
    for _, r in ipairs(rows or {}) do
        options[#options + 1] = {
            title = ('Termin %s: %s'):format(r.id or '?', r.status_label or r.status or '?'),
            description = ('Abholung %s | %s | Absagen: /sperrmuell absagen %s')
                :format(r.pickup_at or '-', r.place_label or '', r.id or ''),
            icon = 'fa-solid fa-couch',
            onSelect = run('sperrmuell absagen ' .. (r.id or '')),
        }
    end
    if #options == 0 then
        options[1] = { title = 'Kein Sperrmuell-Termin',
            description = 'Termin buchen: /sperrmuell buchen',
            icon = 'fa-solid fa-couch', onSelect = run('sperrmuell buchen') }
    end
    options[#options + 1] = { title = 'Neuen Termin buchen',
        description = 'Gebuehr und Wartezeit aus SQL, nur Spielgeld',
        icon = 'fa-solid fa-calendar-check', onSelect = run('sperrmuell buchen') }
    context('eisenach_sperrmuell', 'Sperrmuell Eisenach RP', options)
end)
