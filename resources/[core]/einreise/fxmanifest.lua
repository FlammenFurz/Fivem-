fx_version 'cerulean'
game 'gta5'
lua54 'yes'
name 'einreise'
description 'Eisenach RP Einreise/Whitelist-Menue (SQL), 100% Selfmade'
version '13.0.0'
shared_scripts { '@ox_lib/init.lua', 'config.lua' }
client_scripts { 'client.lua' }
server_scripts { '@oxmysql/lib/MySQL.lua', 'server.lua' }
dependencies { 'ox_lib', 'oxmysql', 'qbx_core', 'datenbank' }
