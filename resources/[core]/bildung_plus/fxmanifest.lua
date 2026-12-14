fx_version 'cerulean'
game 'gta5'
lua54 'yes'
name 'bildung_plus'
description 'Eisenach RP Bildung Plus v22 (SQL): Kurse, Lektionen, Pruefung, Zertifikate, Bildungsausweis, Menues dunkelblau-schwarz mit Orange, 100% Selfmade'
version '22.0.0'
shared_scripts { '@ox_lib/init.lua', 'config.lua' }
client_scripts { 'client.lua' }
server_scripts { '@oxmysql/lib/MySQL.lua', 'server.lua' }
dependencies { 'ox_lib', 'oxmysql', 'qbx_core', 'datenbank', 'menues', 'core' }
