fx_version 'cerulean'
game 'gta5'
lua54 'yes'
name 'ordnungsamt_plus'
description 'Eisenach RP Ordnungsamt Plus v28 (SQL): Ordnungsamt und Verstoesse pruefen per Spieler-Fraktion, Menues dunkelblau-schwarz mit Orange, 100% Selfmade'
version '28.0.0'
shared_scripts { '@ox_lib/init.lua', 'config.lua' }
client_scripts { 'client.lua' }
server_scripts { '@oxmysql/lib/MySQL.lua', 'server.lua' }
dependencies { 'ox_lib', 'oxmysql', 'qbx_core', 'datenbank', 'menues', 'core', 'inventar' }
