-- Eisenach RP v12 Mapping: eigener Ordner, alles SQL, 100% Selfmade.
-- Props/Blips/Marker/Teleport-Innenraeume aus rp_map_props und rp_locations.
lib.callback.register('eisenach_maps:getProps', function()
    return MySQL.query.await('SELECT prop_key, model, x, y, z, heading, category FROM rp_map_props WHERE active = 1') or {}
end)
lib.callback.register('eisenach_maps:getInteriors', function()
    return MySQL.query.await('SELECT interior_key, name, x, y, z, heading, ix, iy, iz, iheading FROM rp_map_interiors WHERE active = 1') or {}
end)
