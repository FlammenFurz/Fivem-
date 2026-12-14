fx_version 'cerulean'
game 'gta5'
lua54 'yes'
name 'fahrzeuge_plus'
description 'Eisenach RP Fahrzeuge Plus v15 (SQL): Autovermietung, Leasing, Fahrzeugversicherung, Kilometerstand, Abschlepp-Auktion'
version '15.0.0'
shared_scripts { '@ox_lib/init.lua', 'config.lua' }
client_scripts { 'client.lua' }
server_scripts { '@oxmysql/lib/MySQL.lua', 'server.lua' }
dependencies { 'ox_lib', 'oxmysql', 'qbx_core', 'datenbank', 'fahrzeuge' }
