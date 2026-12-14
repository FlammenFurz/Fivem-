-- Nur technische Einstellungen. Alle Spielwerte stehen in SQL
-- (rp_target_points, rp_stashes, rp_radio_channels, rp_tuning_catalog,
--  rp_gangs, rp_npc_*, rp_settings) - Migration sql/11_fehlende_teile.sql.
-- Optionale KI-API: Key NUR serverseitig per Convar setzen, NIE im Client:
--   set eisenach_npc_ai_key "PLATZHALTER"  (in server.cfg, nicht teilen)
Config = { Debug = false, SyncDistance = 60.0 }
