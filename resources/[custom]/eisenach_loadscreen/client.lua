CreateThread(function()
    while not NetworkIsSessionStarted() do Wait(500) end
    Wait(1500)
    ShutdownLoadingScreenNui()
end)
