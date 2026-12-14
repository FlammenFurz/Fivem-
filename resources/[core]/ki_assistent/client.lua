RegisterCommand('ki', function()
    lib.registerContext({ id = 'eisenach_ki', title = 'Eisenach KI-Assistent', options = {
        { title = 'Support', description = 'Hilfe und Report', onSelect = function() ExecuteCommand('report') end },
        { title = 'Stadtinfo', description = 'Eisenach, Gotha, Orte', onSelect = function() ExecuteCommand('stadt') end },
        { title = 'Leitstelle-Hilfe', description = '110 Polizei, 112 Rettung/Feuerwehr', onSelect = function() ExecuteCommand('leitstelle') end },
        { title = 'Hauptmenue', description = 'Alle Menues', onSelect = function() ExecuteCommand('menu') end },
    }})
    lib.showContext('eisenach_ki')
end, false)
