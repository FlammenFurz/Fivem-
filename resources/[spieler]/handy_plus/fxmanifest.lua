fx_version 'cerulean'
game 'gta5'
lua54 'yes'
name 'handy_plus'
description 'Eisenach RP Handy Plus v15 (SQL): Gruppenchat, Kalender, Erinnerungen, Lautsprecher, SOS, Kontakt teilen'
version '15.0.0'
shared_scripts { '@ox_lib/init.lua', 'config.lua' }
client_scripts { 'client.lua' }
server_scripts { '@oxmysql/lib/MySQL.lua', 'server.lua' }
dependencies { 'ox_lib', 'oxmysql', 'qbx_core', 'datenbank', 'handy' }
