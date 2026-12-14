fx_version 'cerulean'
game 'gta5'
lua54 'yes'
name 'crime_plus'
description 'Eisenach RP Crime Plus v15 (SQL): Heist-Plaene/Bauplaene, Territoriumskrieg, Hehler Plus, Fluchtplan, Gangsteuer'
version '15.0.0'
shared_scripts { '@ox_lib/init.lua', 'config.lua' }
client_scripts { 'client.lua' }
server_scripts { '@oxmysql/lib/MySQL.lua', 'server.lua' }
dependencies { 'ox_lib', 'oxmysql', 'qbx_core', 'datenbank', 'aktivitaeten', 'gangs' }
