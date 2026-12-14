-- Alle Items kommen aus SQL (rp_items), Bilder aus html/images/<item>.svg.
RegisterCommand('items', function(src)
    if src == 0 then return end
    local rows = MySQL.query.await(
        'SELECT item_key, label, description, category, weight, price, sell_price, stackable, usable, image FROM rp_items WHERE active = 1 ORDER BY category, label') or {}
    TriggerClientEvent('eisenach_items:open', src, rows)
end, false)
-- Einzelnes Item per Befehl, z. B. /iteminfo wasser
RegisterCommand('iteminfo', function(src, args)
    if src == 0 then return end
    local row = MySQL.single.await('SELECT * FROM rp_items WHERE item_key = ? AND active = 1', { args[1] or '' })
    if not row then
        TriggerClientEvent('ox_lib:notify', src, { title = 'Eisenach RP', description = 'Item nicht gefunden. /items zeigt alle.', type = 'error' })
        return
    end
    TriggerClientEvent('eisenach_items:open', src, { row })
end, false)
