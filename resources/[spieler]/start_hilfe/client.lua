-- Eisenach RP v18 Start & Hilfe Client: Menues dunkelblau-schwarz/orange (ox_lib)
local function context(id, title, options)
    lib.registerContext({ id = id, title = title, options = options })
    lib.showContext(id)
end
local function run(cmd)
    return function() ExecuteCommand(cmd) end
end

RegisterNetEvent('start_hilfe:start', function(data)
    data = data or {}
    context('eisenach_start', 'Willkommen in Eisenach RP', {
        { title = ('Erste Schritte: %s/%s fertig'):format(data.tutorialDone or 0, data.tutorialTotal or 0),
          description = data.nextKey and ('Naechster Schritt: ' .. data.nextKey) or 'Tutorial komplett fertig',
          icon = 'fa-solid fa-flag', onSelect = run('tutorial') },
        { title = 'Hilfe-Center', description = 'Anleitungen: Job, Handy, Bank, Haus, Polizei, Notruf',
          icon = 'fa-solid fa-circle-question', onSelect = run('hilfecenter') },
        { title = 'Hauptmenue (F1)', description = 'Alle Funktionen mit Suche, Favoriten und Verlauf',
          icon = 'fa-solid fa-bars', onSelect = run('menues') },
        { title = 'Tagesbonus abholen', description = 'Einmal pro Tag Spielgeld, Streak-Bonus',
          icon = 'fa-solid fa-gift', onSelect = run('tagesbonus') },
        { title = ('Spielzeit: %s Minuten'):format(data.minutes or 0),
          description = 'Meilensteine und Bonus ansehen/abholen',
          icon = 'fa-solid fa-clock', onSelect = run('spielzeit') },
        { title = 'Einstellungen', description = 'HUD, Hinweise, Sounds, Menue-Farbe',
          icon = 'fa-solid fa-gear', onSelect = run('einstellungen') },
        { title = 'Feedback / Bug melden', description = 'Mit /feedback TEXT oder /bugmelden TEXT',
          icon = 'fa-solid fa-comment', onSelect = run('hilfecenter feedback') },
    })
end)

RegisterNetEvent('start_hilfe:tutorial', function(data)
    data = data or {}
    local options = {}
    for _, s in ipairs(data.steps or {}) do
        local isNext = s.step_key == data.nextKey
        options[#options + 1] = {
            title = (s.done and '[Fertig] ' or isNext and '[Jetzt] ' or '[Spaeter] ') .. s.title,
            description = ('%s | Befehl: %s | Belohnung: %s Euro'):format(
                s.description or '', s.command_hint or '', s.reward or 0),
            icon = s.done and 'fa-solid fa-circle-check' or 'fa-solid fa-flag',
            onSelect = isNext and run('tutorial fertig ' .. s.step_key) or nil,
        }
    end
    context('eisenach_tutorial',
        ('Erste Schritte %s/%s'):format(data.doneCount or 0, #(data.steps or {})), options)
end)

RegisterNetEvent('start_hilfe:help', function(rows)
    local options = {}
    for _, r in ipairs(rows or {}) do
        options[#options + 1] = {
            title = r.title,
            description = ('[%s] %s%s'):format(r.category or '', r.body or '',
                r.command_hint and r.command_hint ~= '' and (' | ' .. r.command_hint) or ''),
            icon = 'fa-solid fa-book-open',
        }
    end
    if #options == 0 then
        options[1] = { title = 'Nichts gefunden', description = 'Andere Suche: /hilfecenter job', icon = 'fa-solid fa-magnifying-glass' }
    end
    context('eisenach_hilfe', 'Hilfe-Center Eisenach RP', options)
end)

RegisterNetEvent('start_hilfe:settings', function(defs)
    local options = {}
    for _, d in ipairs(defs or {}) do
        options[#options + 1] = {
            title = ('%s: %s'):format(d.label, d.value),
            description = 'Aendern: /einstellungen ' .. d.setting_key .. ' WERT | Erlaubt: ' .. (d.allowed_values or ''),
            icon = 'fa-solid fa-gear',
        }
    end
    context('eisenach_einstellungen', 'Meine Einstellungen', options)
end)

RegisterNetEvent('start_hilfe:settingsChanged', function(key, value)
    print(('[Eisenach RP] Einstellung %s = %s'):format(tostring(key), tostring(value)))
end)

RegisterNetEvent('start_hilfe:playtime', function(data)
    data = data or {}
    local options = {
        { title = ('Spielzeit gesamt: %s Minuten'):format(data.minutes or 0),
          description = 'Bonus abholen mit dem Punkt unten oder /spielzeit abholen',
          icon = 'fa-solid fa-clock' },
    }
    for _, r in ipairs(data.rewards or {}) do
        options[#options + 1] = {
            title = (r.claimed and '[Abgeholt] ' or r.ready and '[Bereit] ' or '[Offen] ') .. r.label,
            description = ('Ab %s Minuten: %s Euro Spielgeld'):format(r.minutes_required, r.reward),
            icon = 'fa-solid fa-medal',
            onSelect = r.ready and run('spielzeit abholen') or nil,
        }
    end
    context('eisenach_spielzeit', 'Spielzeit und Bonus', options)
end)
