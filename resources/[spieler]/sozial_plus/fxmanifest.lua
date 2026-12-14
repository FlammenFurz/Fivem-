fx_version 'cerulean'
game 'gta5'
lua54 'yes'
name 'sozial_plus'
description 'Eisenach RP Sozial Plus v20 (SQL): Freunde, Blockieren, Ruf, Status/Stimmung, Geschenke nur Spielgeld, Menues dunkelblau-schwarz mit Orange, 100% Selfmade'
version '20.0.0'
shared_scripts { '@ox_lib/init.lua', 'config.lua' }
client_scripts { 'client.lua' }
server_scripts { '@oxmysql/lib/MySQL.lua', 'server.lua' }
dependencies { 'ox_lib', 'oxmysql', 'qbx_core', 'datenbank', 'menues', 'core' }
