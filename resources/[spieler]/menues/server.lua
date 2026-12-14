-- Eisenach RP v12 Menues: Punkte/Kategorien/Farben aus SQL, 100% Selfmade.
lib.callback.register('menues:getAll', function()
    local items = MySQL.query.await('SELECT menu_key, category, title, subtitle, icon, command, sort_order FROM rp_menu_items WHERE active = 1 ORDER BY category, sort_order') or {}
    local theme = MySQL.query.await('SELECT setting_key, setting_value FROM rp_menu_theme') or {}
    return { items = items, theme = theme }
end)
