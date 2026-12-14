-- Eisenach RP v24 Inventar Client: eigenes Menue F2 dunkel/orange,
-- ox_inventory-Anbindung, Gewicht aktuell/max, Hotbar, Lager.
local function context(id, title, options)
    lib.registerContext({ id = id, title = title, options = options })
    lib.showContext(id)
end
local function run(cmd)
    return function() ExecuteCommand(cmd) end
end

RegisterCommand('inventar', function()
    TriggerServerEvent('inventar:open')
end, false)
RegisterCommand('inventarox', function()
    local ok = pcall(function() exports.ox_inventory:openInventory() end)
    if not ok then
        lib.notify({ title = 'Inventar Eisenach RP',
            description = 'ox_inventory nicht verfuegbar. /items zeigt alle Items mit Bildern.',
            type = 'error' })
    end
end, false)
CreateThread(function()
    while not exports.datenbank:IsClientReady() do Wait(100) end
    local cfg = exports.datenbank:GetClientConfig('handy')
    local key = (cfg and cfg.Keys and cfg.Keys.inventar) or 'F2'
    RegisterKeyMapping('inventar', 'Inventar oeffnen', 'keyboard', key)
end)

RegisterNetEvent('inventar:menu', function(data)
    data = data or {}
    local options = {
        { title = ('Gewicht: %s / %s kg%s'):format(data.weightKg or '0', data.maxKg or '0',
              data.full and ' - VOLL' or ''),
          description = data.bonus and ('Rucksack/Tasche Bonus: +%s kg'):format(data.bonusKg or '0')
              or 'Rucksack oder Tasche als Item erhoeht das Limit',
          icon = 'fa-solid fa-weight-hanging' },
        { title = 'ox_inventory oeffnen', description = 'Ziehen, sortieren, Hotbar 1-5',
          icon = 'fa-solid fa-box-open', onSelect = run('inventarox') },
        { title = 'Hotbar ansehen', description = 'Slots 1-5, setzen: /hotbar SLOT ITEM',
          icon = 'fa-solid fa-layer-group', onSelect = run('hotbar') },
        { title = 'Mein Lager', description = 'Persoenliches Lager, getrennt vom Inventar',
          icon = 'fa-solid fa-warehouse', onSelect = run('meinlager') },
        { title = 'Hauslager', description = 'Lager deines Hauses in der Naehe',
          icon = 'fa-solid fa-house', onSelect = run('lager') },
        { title = 'Fahrzeuglager', description = 'Kofferraum: /fahrzeuglager KENNZEICHEN',
          icon = 'fa-solid fa-car', onSelect = run('fahrzeuglager') },
    }
    for _, it in ipairs(data.items or {}) do
        options[#options + 1] = {
            title = ('%s x%s (%s kg)'):format(it.label or it.name, it.count or 1, it.weightKg or '0'),
            description = ('%s | Benutzen: /itemnutzen %s | Zeigen: /itemzeigen ID %s | Geben: /itemgeben ID %s | Wegwerfen: /itemwegwerfen %s')
                :format(it.category or 'Item', it.name, it.name, it.name, it.name),
            icon = 'fa-solid fa-box',
            onSelect = run('itemnutzen ' .. it.name),
        }
    end
    if #(data.items or {}) == 0 then
        options[#options + 1] = { title = 'Inventar leer',
            description = 'Items bekommst du bei Jobs, Shops und Behoerden',
            icon = 'fa-solid fa-box-open' }
    end
    options[#options + 1] = { title = 'Hauptmenue (F1)',
        description = 'Alle Funktionen mit Suche und Favoriten',
        icon = 'fa-solid fa-bars', onSelect = run('menues') }
    context('eisenach_inventar', 'Inventar Eisenach RP', options)
end)

RegisterNetEvent('inventar:hotbar', function(rows)
    local options = {}
    for _, r in ipairs(rows or {}) do
        options[#options + 1] = {
            title = ('Slot %s: %s'):format(r.slot, r.label or r.item_key or 'leer'),
            description = r.item_key and ('Benutzen: /itemnutzen %s'):format(r.item_key)
                or 'Setzen: /hotbar SLOT ITEM',
            icon = 'fa-solid fa-layer-group',
            onSelect = r.item_key and run('itemnutzen ' .. r.item_key) or nil,
        }
    end
    context('eisenach_hotbar', 'Hotbar Eisenach RP', options)
end)

RegisterNetEvent('inventar:openStash', function(stashKey)
    local ok = pcall(function() exports.ox_inventory:openInventory('stash', stashKey) end)
    if not ok then
        lib.notify({ title = 'Inventar Eisenach RP',
            description = 'Lager konnte nicht geoeffnet werden.', type = 'error' })
    end
end)
