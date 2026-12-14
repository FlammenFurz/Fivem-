-- Eisenach RP v17 Menues ueberall: Kategorien/Punkte/Farben/Favoriten/Verlauf/Targets aus SQL.
-- 100% Selfmade. Jede Funktion ueber F1-Menue erreichbar, Befehle bleiben.
local function cid(src)
    local ok, p = pcall(function() return exports.qbx_core:GetPlayer(src) end)
    if ok and p and p.PlayerData then return p.PlayerData.citizenid end
    return nil
end
local function notify(src, msg, typ)
    TriggerClientEvent('ox_lib:notify', src, { title = 'Eisenach RP Menü', description = msg, type = typ or 'inform' })
end

lib.callback.register('menues:getAll', function(src)
    local c = cid(src)
    local categories = MySQL.query.await(
        'SELECT category, label, icon, sort_order FROM rp_menu_categories WHERE active = 1 ORDER BY sort_order') or {}
    local items = MySQL.query.await(
        'SELECT menu_key, category, title, subtitle, icon, command, sort_order FROM rp_menu_items WHERE active = 1 ORDER BY category, sort_order') or {}
    local theme = MySQL.query.await('SELECT setting_key, setting_value FROM rp_menu_theme') or {}
    local favorites, history = {}, {}
    if c then
        favorites = MySQL.query.await(
            'SELECT menu_key FROM rp_menu_favorites WHERE citizenid = ? ORDER BY created_at', { c }) or {}
        history = MySQL.query.await(
            [[SELECT h.menu_key, MAX(h.used_at) AS used_at FROM rp_menu_history h
              WHERE h.citizenid = ? GROUP BY h.menu_key ORDER BY used_at DESC LIMIT 30]], { c }) or {}
    end
    return { categories = categories, items = items, theme = theme, favorites = favorites, history = history }
end)

lib.callback.register('menues:toggleFavorite', function(src, menuKey)
    local c = cid(src)
    if not c or type(menuKey) ~= 'string' then return false end
    local exists = MySQL.single.await('SELECT menu_key FROM rp_menu_items WHERE menu_key = ? AND active = 1', { menuKey })
    if not exists then return false end
    local fav = MySQL.single.await(
        'SELECT menu_key FROM rp_menu_favorites WHERE citizenid = ? AND menu_key = ?', { c, menuKey })
    if fav then
        MySQL.update.await('DELETE FROM rp_menu_favorites WHERE citizenid = ? AND menu_key = ?', { c, menuKey })
        return false
    end
    MySQL.insert.await('INSERT IGNORE INTO rp_menu_favorites (citizenid, menu_key) VALUES (?, ?)', { c, menuKey })
    return true
end)

-- Verlauf serverseitig: nur echte Menuepunkte, Limit aus SQL-Setting
RegisterNetEvent('menues:logUse', function(menuKey)
    local src = source
    local c = cid(src)
    if not c or type(menuKey) ~= 'string' then return end
    local exists = MySQL.single.await('SELECT menu_key FROM rp_menu_items WHERE menu_key = ? AND active = 1', { menuKey })
    if not exists then return end
    MySQL.insert.await('INSERT INTO rp_menu_history (citizenid, menu_key) VALUES (?, ?)', { c, menuKey })
    local limit = 30
    local ok, v = pcall(function() return exports.datenbank:GetSetting('menu_history_limit') end)
    if ok and tonumber(v) then limit = math.max(5, math.min(100, math.floor(tonumber(v)))) end
    MySQL.update.await(
        [[DELETE FROM rp_menu_history WHERE citizenid = ? AND id NOT IN
          (SELECT id FROM (SELECT id FROM rp_menu_history WHERE citizenid = ? ORDER BY used_at DESC, id DESC LIMIT ?) AS keep_rows)]],
        { c, c, limit })
end)

lib.callback.register('menues:getTargets', function()
    return MySQL.query.await(
        [[SELECT t.target_key, t.category, t.label, t.radius, l.x, l.y, l.z
          FROM rp_menu_targets t JOIN rp_locations l ON l.loc_key = t.loc_key
          WHERE t.active = 1 AND l.active = 1]]) or {}
end)

local function openCategory(src, category)
    if src == 0 then print('[menues] Kategorie: ' .. category) return end
    TriggerClientEvent('menues:open', src, category)
end

RegisterCommand('menues', function(src) openCategory(src, 'haupt') end, false)
RegisterCommand('bereich', function(src, args)
    local cat = (args[1] or 'haupt'):lower()
    local row = MySQL.single.await('SELECT category FROM rp_menu_categories WHERE category = ? AND active = 1', { cat })
    if not row then
        local rows = MySQL.query.await('SELECT category FROM rp_menu_categories WHERE active = 1 ORDER BY sort_order') or {}
        local names = {}
        for _, r in ipairs(rows) do names[#names + 1] = r.category end
        notify(src, 'Bereiche: ' .. table.concat(names, ', '), 'inform')
        return
    end
    openCategory(src, cat)
end, false)
RegisterCommand('favoriten', function(src) openCategory(src, 'favoriten') end, false)
RegisterCommand('menueverlauf', function(src) openCategory(src, 'verlauf') end, false)
RegisterCommand('menuesuche', function(src, args)
    if src == 0 then return end
    TriggerClientEvent('menues:openSearch', src, table.concat(args, ' '))
end, false)

-- Direkte Bereichs-Menues (alle Funktionen auch ohne F1 erreichbar)
local direct = {
    polizeimenu = 'polizei', feuerwehrmenu = 'feuerwehr', rettungsmenu = 'rettung',
    gerichtsmenu = 'gericht', fraktionsmenu = 'fraktion', jobmenu = 'job',
    handymenu = 'handy', hausmenu = 'haus', crimemenu = 'crime',
    stadtmenu = 'stadt', freizeitmenu = 'freizeit', inventarmenu = 'inventar',
    charaktermenu = 'charakter', emotemenu = 'emotes', adminmenu = 'admin',
}
for cmd, cat in pairs(direct) do
    RegisterCommand(cmd, function(src) openCategory(src, cat) end, false)
end
