fx_version 'cerulean'
game 'gta5'
lua54 'yes'
name 'mining'
description 'Eisenach RP Mining-Job (SQL): fiktiver Wartburg-Coin, nur Spielgeld, kein echtes Krypto'
version '13.0.0'
shared_scripts { '@ox_lib/init.lua', 'config.lua' }
client_scripts { 'client.lua' }
server_scripts { '@oxmysql/lib/MySQL.lua', 'server.lua' }
dependencies { 'ox_lib', 'oxmysql', 'qbx_core', 'datenbank' }
