-- Eisenach RP Einreise Client: Menue dunkel/orange (ox_lib)
RegisterNetEvent('einreise:menu', function(data)
    local options = {
        { title = 'Status: ' .. tostring(data.status or 'keine Bewerbung'), description = 'Einreise nach Eisenach RP', icon = 'fa-solid fa-plane-arrival' },
        { title = 'Regeln lesen', description = 'RP-Regeln, Leitstelle 110/112, kein echtes Krypto', icon = 'fa-solid fa-book', onSelect = function() ExecuteCommand('regeln') end },
        { title = 'Bewerbung schreiben', description = 'Warum du in Eisenach leben willst', icon = 'fa-solid fa-pen', onSelect = function()
            local input = lib.inputDialog('Einreise-Bewerbung', { { type = 'textarea', label = 'Deine Bewerbung', required = true } })
            if input and input[1] then TriggerServerEvent('einreise:apply', input[1]) end
        end },
    }
    lib.registerContext({ id = 'eisenach_einreise', title = 'Einreise Eisenach RP', options = options })
    lib.showContext('eisenach_einreise')
end)
