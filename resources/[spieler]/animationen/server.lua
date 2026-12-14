-- Eisenach RP v12 Animationen: alles SQL, 100% Selfmade.
lib.callback.register('animationen:getAll', function()
    return MySQL.query.await('SELECT emote_key, name, category, dict, clip, duration_ms, prop_model, prop_bone, loop FROM rp_animations WHERE active = 1 ORDER BY category, name') or {}
end)
