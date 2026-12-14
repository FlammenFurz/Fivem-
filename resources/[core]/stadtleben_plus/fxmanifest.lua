fx_version 'cerulean'
game 'gta5'
lua54 'yes'
name 'stadtleben_plus'
description 'Eisenach RP Stadtleben Plus v15 (SQL): Veranstaltungen, Tourismus/Hotel, Gerichtstermine, Anwalt, Fuehrerscheinklassen, Saison'
version '15.0.0'
shared_scripts { '@ox_lib/init.lua', 'config.lua' }
client_scripts { 'client.lua' }
server_scripts { '@oxmysql/lib/MySQL.lua', 'server.lua' }
dependencies { 'ox_lib', 'oxmysql', 'qbx_core', 'datenbank', 'stadt', 'gericht' }
