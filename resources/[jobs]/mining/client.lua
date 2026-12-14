-- Eisenach RP Mining Client: Menue dunkel/orange (ox_lib), Wegpunkt, Fortschritt
RegisterNetEvent('mining:menu', function(data)
    local options = {}
    options[#options + 1] = {
        title = 'Wartburg-Coin: ' .. tostring(data.coins or 0),
        description = 'Fiktive Spielwaehrung, nur Spielgeld. Kurs: ' .. tostring(data.rate or 0) .. ' Euro/Coin, Tageslimit ' .. tostring(data.dailyLimit or 0) .. ' Euro.',
        icon = 'fa-solid fa-coins',
    }
    for _, rig in ipairs(data.rigs or {}) do
        options[#options + 1] = {
            title = rig.label .. (rig.owned and ' (deine Anlage)' or ''),
            description = ('Preis %s Euro | Ertrag %s Coin/Std. | Strom %s Euro/Std. | Zustand %s%%'):format(
                rig.price, rig.coins_per_hour, rig.power_cost_hour, rig.condition_pct or 100),
            icon = 'fa-solid fa-server',
            onSelect = function()
                if rig.owned then ExecuteCommand('mining starten ' .. rig.rig_key)
                else ExecuteCommand('mining kaufen ' .. rig.rig_key) end
            end,
        }
    end
    options[#options + 1] = { title = 'Coins verkaufen', description = 'Wartburg-Coin in Spielgeld (Euro aufs Konto) tauschen', icon = 'fa-solid fa-money-bill', onSelect = function() ExecuteCommand('mining verkaufen') end }
    options[#options + 1] = { title = 'Anlage warten', description = 'Zustand wieder auf 100 Prozent bringen', icon = 'fa-solid fa-screwdriver-wrench', onSelect = function() ExecuteCommand('mining warten') end }
    options[#options + 1] = { title = 'Uebertakten', description = 'Mehr Ertrag, aber Hitze und Verschleiss steigen', icon = 'fa-solid fa-fire', onSelect = function() ExecuteCommand('mining uebertakten') end }
    lib.registerContext({ id = 'eisenach_mining', title = 'Mining Eisenach - nur Spielgeld', options = options })
    lib.showContext('eisenach_mining')
end)
RegisterNetEvent('mining:waypoint', function(x, y)
    if x and y then SetNewWaypoint(x + 0.0, y + 0.0) end
end)
RegisterNetEvent('mining:progress', function(durationSec, label)
    if lib.progressBar then
        lib.progressBar({ duration = (tonumber(durationSec) or 30) * 1000, label = label or 'Mining laeuft', useWhileDead = false, canCancel = true })
    end
end)
