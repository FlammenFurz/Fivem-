-- Eisenach RP v20 Sozial Plus Client: Menues dunkelblau-schwarz/orange (ox_lib).
local function context(id, title, options)
    lib.registerContext({ id = id, title = title, options = options })
    lib.showContext(id)
end
local function run(cmd)
    return function() ExecuteCommand(cmd) end
end

RegisterNetEvent('sozial_plus:menu', function(data)
    data = data or {}
    context('eisenach_sozial', 'Sozial Eisenach RP', {
        { title = ('Freunde: %s | Anfragen offen: %s'):format(data.friends or 0, data.pending or 0),
          description = 'Freundesliste und Anfragen ansehen',
          icon = 'fa-solid fa-user-group', onSelect = run('freunde') },
        { title = 'Freund hinzufuegen',
          description = 'Mit Spieler-ID: /freund ID',
          icon = 'fa-solid fa-user-plus', onSelect = run('freund') },
        { title = ('Mein Ruf: %s Punkte'):format(data.reputation or 0),
          description = 'Ruf von anderen Spielern, einmal pro Tag je Spieler',
          icon = 'fa-solid fa-star', onSelect = run('meinruf') },
        { title = ('Status: %s'):format(data.status or 'kein Status'),
          description = 'Setzen mit /status TEXT, Stimmung mit /stimmung',
          icon = 'fa-solid fa-comment', onSelect = run('stimmung') },
        { title = 'Geschenk geben',
          description = 'Nur Spielgeld, in der Naehe: /geschenk ID BETRAG',
          icon = 'fa-solid fa-gift', onSelect = run('geschenk') },
        { title = 'Blockierte Spieler',
          description = 'Blockliste ansehen und entsperren',
          icon = 'fa-solid fa-ban', onSelect = run('blockliste') },
        { title = 'Hauptmenue (F1)', description = 'Alle Funktionen mit Suche und Favoriten',
          icon = 'fa-solid fa-bars', onSelect = run('menues') },
    })
end)

RegisterNetEvent('sozial_plus:friends', function(data)
    data = data or {}
    local options = {}
    for _, r in ipairs(data.pending or {}) do
        options[#options + 1] = {
            title = ('Anfrage von %s'):format(r.name or r.citizenid or '?'),
            description = ('Annehmen: /freundannehmen %s | Ablehnen: /freundablehnen %s')
                :format(r.citizenid or '', r.citizenid or ''),
            icon = 'fa-solid fa-user-clock',
        }
    end
    for _, r in ipairs(data.friends or {}) do
        options[#options + 1] = {
            title = ('%s%s'):format(r.name or r.citizenid or '?', r.online and ' (online)' or ''),
            description = ('Status: %s | Entfernen: /freundentfernen %s')
                :format(r.status_text or '-', r.citizenid or ''),
            icon = 'fa-solid fa-user-check',
        }
    end
    if #options == 0 then
        options[1] = { title = 'Noch keine Freunde',
            description = 'Hinzufuegen mit /freund SPIELER_ID', icon = 'fa-solid fa-user-plus' }
    end
    context('eisenach_freunde', 'Meine Freunde', options)
end)

RegisterNetEvent('sozial_plus:blocks', function(rows)
    local options = {}
    for _, r in ipairs(rows or {}) do
        options[#options + 1] = {
            title = r.name or r.blocked_citizenid or '?',
            description = ('Entsperren: /entblocken %s'):format(r.blocked_citizenid or ''),
            icon = 'fa-solid fa-ban',
        }
    end
    if #options == 0 then
        options[1] = { title = 'Niemand blockiert',
            description = 'Blockieren mit /blockieren SPIELER_ID', icon = 'fa-solid fa-circle-check' }
    end
    context('eisenach_blockliste', 'Blockierte Spieler', options)
end)

RegisterNetEvent('sozial_plus:moods', function(rows)
    local options = {}
    for _, r in ipairs(rows or {}) do
        options[#options + 1] = {
            title = r.label or r.mood_key or '?',
            description = ('Waehlen: /stimmung %s'):format(r.mood_key or ''),
            icon = 'fa-solid fa-face-smile',
            onSelect = run('stimmung ' .. (r.mood_key or '')),
        }
    end
    if #options == 0 then
        options[1] = { title = 'Keine Stimmungen', description = 'Bitte spaeter erneut versuchen.',
            icon = 'fa-solid fa-face-meh' }
    end
    context('eisenach_stimmung', 'Meine Stimmung', options)
end)

RegisterNetEvent('sozial_plus:reputation', function(data)
    data = data or {}
    local options = {
        { title = ('Mein Ruf: %s Punkte'):format(data.points or 0),
          description = ('Bewertungen gesamt: %s'):format(data.total or 0),
          icon = 'fa-solid fa-star' },
    }
    for _, r in ipairs(data.recent or {}) do
        options[#options + 1] = {
            title = ('%s: +%s Ruf'):format(r.name or '?', r.points or 1),
            description = r.reason or 'ohne Grund',
            icon = 'fa-solid fa-thumbs-up',
        }
    end
    context('eisenach_ruf', 'Mein Ruf in Eisenach', options)
end)
