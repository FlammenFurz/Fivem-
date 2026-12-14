fx_version 'cerulean'
game 'gta5'
lua54 'yes'
name 'freizeit_plus'
description 'Eisenach RP Freizeit Plus v15 (SQL): Vereine, Sportturniere, Sammlungen, Hobbys, Garten Plus'
version '15.0.0'
shared_scripts { '@ox_lib/init.lua', 'config.lua' }
client_scripts { 'client.lua' }
server_scripts { '@oxmysql/lib/MySQL.lua', 'server.lua' }
dependencies { 'ox_lib', 'oxmysql', 'qbx_core', 'datenbank', 'aktivitaeten' }
