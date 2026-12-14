-- Eisenach RP v25 Energie Plus Client: Menues dunkelblau-schwarz/orange.
local function context(id, title, options)
    lib.registerContext({ id = id, title = title, options = options })
    lib.showContext(id)
end
local function run(cmd)
    return function() ExecuteCommand(cmd) end
end

RegisterNetEvent('energie_plus:menu', function(data)
    data = data or {}
    local options = {
        { title = ('Stadtwerke: %s'):format(data.place or 'Eisenach / Gotha'),
          description = data.near and 'Du bist an einer Stadtwerke-Station.'
              or 'Vertraege und Solar nur an den Stadtwerken Eisenach/Gotha.',
          icon = 'fa-solid fa-bolt' },
        { title = 'Stromvertrag', description = 'Tarife ansehen und abschliessen',
          icon = 'fa-solid fa-plug', onSelect = run('stromvertrag') },
        { title = 'Meine Vertraege', description = 'Strom, Wasser, Gas und Solar',
          icon = 'fa-solid fa-file-contract', onSelect = run('meinevertraege') },
        { title = 'Zaehlerstand melden', description = 'Verbrauch eintragen: /zaehlerstand strom',
          icon = 'fa-solid fa-gauge', onSelect = run('zaehlerstand') },
        { title = 'Abschlag zahlen', description = 'Monatlichen Abschlag nur Spielgeld zahlen',
          icon = 'fa-solid fa-money-bill', onSelect = run('abschlag') },
        { title = 'Solaranlage', description = 'Installieren und Ertrag abholen',
          icon = 'fa-solid fa-solar-panel', onSelect = run('solar') },
        { title = 'Stoerung melden', description = 'Stadtwerke-Spieler kommen: /stoerungmelden TEXT',
          icon = 'fa-solid fa-triangle-exclamation', onSelect = run('stoerungmelden') },
        { title = 'Energiebilanz', description = 'Vertraege, Verbrauch und Zahlungen',
          icon = 'fa-solid fa-chart-simple', onSelect = run('energiebilanz') },
        { title = 'Stadtwerke Queue (Job)', description = 'Nur Stadtwerke im Dienst: Stoerungen annehmen/beheben',
          icon = 'fa-solid fa-screwdriver-wrench', onSelect = run('energiequeue') },
        { title = 'Hauptmenue (F1)', description = 'Alle Funktionen mit Suche und Favoriten',
          icon = 'fa-solid fa-bars', onSelect = run('menues') },
    }
    context('eisenach_energie', 'Energie Eisenach RP', options)
end)

RegisterNetEvent('energie_plus:contracts', function(rows)
    local options = {}
    for _, r in ipairs(rows or {}) do
        options[#options + 1] = {
            title = ('Vertrag %s: %s (%s)'):format(r.id or '?', r.label or r.tariff_key or '?',
                r.status or '?'),
            description = ('Zaehlerstand %s | Abschlag %s Euro Spielgeld | Kuendigen: /vertragkuendigen %s')
                :format(r.meter_reading or 0, r.monthly_fee or 0, r.id or ''),
            icon = 'fa-solid fa-file-contract',
            onSelect = run('energiebilanz'),
        }
    end
    if #options == 0 then
        options[1] = { title = 'Kein Vertrag',
            description = 'An den Stadtwerken abschliessen: /stromvertrag',
            icon = 'fa-solid fa-plug', onSelect = run('stromvertrag') }
    end
    options[#options + 1] = { title = 'Neuer Vertrag',
        description = 'Tarife Strom, Wasser, Gas aus SQL',
        icon = 'fa-solid fa-plus', onSelect = run('stromvertrag') }
    context('eisenach_energie_vertraege', 'Meine Energie-Vertraege', options)
end)

RegisterNetEvent('energie_plus:queue', function(rows)
    local options = {}
    for _, r in ipairs(rows or {}) do
        options[#options + 1] = {
            title = ('Stoerung %s: %s'):format(r.id or '?', r.status or '?'),
            description = ('%s | Kunde %s | Annehmen: /stoerungannehmen %s, Beheben vor Ort: /stoerungbeheben %s')
                :format(r.description or '', r.customer_name or '?', r.id or '', r.id or ''),
            icon = 'fa-solid fa-screwdriver-wrench',
            onSelect = run('stoerungannehmen ' .. (r.id or '')),
        }
    end
    if #options == 0 then
        options[1] = { title = 'Keine offene Stoerung',
            description = 'Alles laeuft in Eisenach und Gotha.',
            icon = 'fa-solid fa-circle-check' }
    end
    context('eisenach_energie_queue', 'Stadtwerke Stoerungen', options)
end)
