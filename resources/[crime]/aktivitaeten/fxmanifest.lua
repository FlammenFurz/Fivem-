fx_version 'cerulean'
game 'gta5'
lua54 'yes'
name 'aktivitaeten'
description 'Eisenach RP: Aktivitaeten, Crime und NPC-Zeugen (100% Selfmade, alles SQL)'
version '10.0.0'
shared_scripts { '@ox_lib/init.lua', 'config.lua' }
client_scripts { 'client.lua' }
server_scripts { '@oxmysql/lib/MySQL.lua', 'server.lua' }
dependencies { 'ox_lib', 'oxmysql', 'qbx_core', 'ox_inventory', 'datenbank', 'core', 'handy' }
