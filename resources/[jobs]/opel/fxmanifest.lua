fx_version 'cerulean'
game 'gta5'
lua54 'yes'
name 'opel'
description 'Eisenach RP Opel-Werk (SQL): Produktionskette, Qualitaet, Schichtziel'
version '10.0.0'
shared_scripts { '@ox_lib/init.lua', 'config.lua' }
client_scripts { 'client.lua' }
server_scripts { '@oxmysql/lib/MySQL.lua', 'server.lua' }
dependencies { 'ox_lib', 'oxmysql', 'qbx_core', 'datenbank' }
