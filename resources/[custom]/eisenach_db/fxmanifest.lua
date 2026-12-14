fx_version 'cerulean'
game 'gta5'
lua54 'yes'
name 'eisenach_db'
description 'Eisenach RP Datenbank-Zentrale: alle Spieldaten aus SQL (Cache, /dbreload)'
version '1.0.0'
shared_scripts { '@ox_lib/init.lua', 'config.lua' }
client_scripts { 'client.lua' }
server_scripts { '@oxmysql/lib/MySQL.lua', 'server.lua' }
dependencies { 'ox_lib', 'oxmysql' }
