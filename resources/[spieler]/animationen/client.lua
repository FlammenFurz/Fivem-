-- Emote-Menue /emote: Animationen aus SQL, Prop an Knochen, Abbruch mit X.
local currentProp = nil
local function stopEmote()
    ClearPedTasks(PlayerPedId())
    if currentProp and DoesEntityExist(currentProp) then DeleteObject(currentProp) end
    currentProp = nil
end
local function playEmote(e)
    stopEmote()
    RequestAnimDict(e.dict)
    local t = GetGameTimer() + 3000
    while not HasAnimDictLoaded(e.dict) and GetGameTimer() < t do Wait(10) end
    if not HasAnimDictLoaded(e.dict) then return end
    local flags = (tonumber(e.loop) == 1) and 1 or 0
    TaskPlayAnim(PlayerPedId(), e.dict, e.clip, 8.0, -8.0, tonumber(e.duration_ms) or -1, flags, 0, false, false, false)
    if e.prop_model and e.prop_model ~= '' then
        local model = joaat(e.prop_model)
        RequestModel(model)
        t = GetGameTimer() + 3000
        while not HasModelLoaded(model) and GetGameTimer() < t do Wait(10) end
        if HasModelLoaded(model) then
            currentProp = CreateObject(model, 0.0, 0.0, 0.0, true, true, false)
            AttachEntityToEntity(currentProp, PlayerPedId(), GetPedBoneIndex(PlayerPedId(), tonumber(e.prop_bone) or 28422), 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, true, true, false, true, 1, true)
        end
    end
end
RegisterCommand('emote', function()
    local list = lib.callback.await('animationen:getAll', false) or {}
    local options = {}
    for _, e in ipairs(list) do
        options[#options + 1] = { title = e.name, description = e.category .. ' · /emote ' .. e.emote_key,
            onSelect = function() playEmote(e) end }
    end
    lib.registerContext({ id = 'eisenach_emotes', title = 'Animationen', options = options })
    lib.showContext('eisenach_emotes')
end, false)
RegisterCommand('emotestop', stopEmote, false)
RegisterKeyMapping('emotestop', 'Animation abbrechen', 'keyboard', 'X')
