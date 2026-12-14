fx_version 'cerulean'
game 'gta5'
lua54 'yes'
name 'pflege_plus'
description 'Eisenach RP Pflege Plus v27 (SQL): Seniorenheim und ambulanter Pflegedienst per Spieler-Fraktion, Menues dunkelblau-schwarz mit Orange, 100% Selfmade'
version '27.0.0'
shared_scripts { '@ox_lib/init.lua', 'config.lua' }
client_scripts { 'client.lua' }
server_scripts { '@oxmysql/lib/MySQL.lua', 'server.lua' }
dependencies { 'ox_lib', 'oxmysql', 'qbx_core', 'datenbank', 'menues', 'core', 'inventar' }
