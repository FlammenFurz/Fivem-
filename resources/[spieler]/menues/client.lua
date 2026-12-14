-- Menues oeffnen: /menu oder F1, ESC schliesst, Maus + Tastatur.
local open = false
local function setOpen(state, category)
    open = state
    SetNuiFocus(state, state)
    SendNUIMessage({ action = state and 'open' or 'close', category = category or 'haupt' })
    if state then
        local data = lib.callback.await('menues:getAll', false)
        SendNUIMessage({ action = 'data', items = data.items, theme = data.theme })
    end
end
RegisterCommand('menu', function() setOpen(not open, 'haupt') end, false)
RegisterKeyMapping('menu', 'Eisenach RP Hauptmenue', 'keyboard', 'F1')
RegisterNUICallback('close', function(_, cb) setOpen(false) cb('ok') end)
RegisterNUICallback('select', function(data, cb)
    setOpen(false)
    if data and data.command and data.command ~= '' then ExecuteCommand(data.command) end
    cb('ok')
end)
