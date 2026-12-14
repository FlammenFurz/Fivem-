fx_version 'cerulean'
game 'gta5'
lua54 'yes'
name 'start_hilfe'
description 'Eisenach RP Start und Hilfe v18 (SQL): Tutorial Erste Schritte, Hilfe-Center, Spieler-Einstellungen, Feedback/Bugmelden, Spielzeit- und Tagesbonus - Menues dunkelblau-schwarz mit Orange, 100% Selfmade'
version '18.0.0'
shared_scripts { '@ox_lib/init.lua', 'config.lua' }
client_scripts { 'client.lua' }
server_scripts { '@oxmysql/lib/MySQL.lua', 'server.lua' }
dependencies { 'ox_lib', 'oxmysql', 'qbx_core', 'datenbank', 'menues' }
