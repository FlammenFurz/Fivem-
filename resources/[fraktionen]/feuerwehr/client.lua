-- Eisenach RP Feuerwehr Client: E57-Heulton + Divera-Melder (NUI/WebAudio, eigener Ton)
-- E57-Sirene + Divera-Melder (NUI/WebAudio, eigener Ton)
RegisterNetEvent('feuerwehr:siren', function(volume, duration, repeats, cityKey)
    SendNUIMessage({ action = 'siren', volume = volume, duration = duration, repeats = repeats })
    lib.notify({ title = 'Feuerwehr', description = 'E57-Sirene ' .. (cityKey == 'gotha' and 'Gotha' or 'Eisenach')
        .. ': Feuerwehr-Alarm in der Stadt!', type = 'error' })
end)
RegisterNetEvent('feuerwehr:pager', function(faction, alert, volume)
    SendNUIMessage({ action = 'pager', faction = faction, keyword = alert.keyword,
        description = alert.description, priority = alert.priority, city = alert.cityKey,
        siren = alert.siren == true, volume = volume })
    if alert.x and alert.y then SetNewWaypoint(tonumber(alert.x) + 0.0, tonumber(alert.y) + 0.0) end
end)


