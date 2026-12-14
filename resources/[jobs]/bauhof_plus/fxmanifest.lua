fx_version 'cerulean'
game 'gta5'
lua54 'yes'
name 'bauhof_plus'
description 'Eisenach RP Bauhof Plus v26 (SQL): Bauhof-Job, Strassenschaeden melden, Reparaturen per Spieler-Job, Winterdienst, Material, Menues dunkelblau-schwarz mit Orange, 100% Selfmade'
version '26.0.0'
shared_scripts { '@ox_lib/init.lua', 'config.lua' }
client_scripts { 'client.lua' }
server_scripts { '@oxmysql/lib/MySQL.lua', 'server.lua' }
dependencies { 'ox_lib', 'oxmysql', 'qbx_core', 'datenbank', 'menues', 'core', 'inventar' }
