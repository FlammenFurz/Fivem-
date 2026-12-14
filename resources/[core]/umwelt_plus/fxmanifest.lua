fx_version 'cerulean'
game 'gta5'
lua54 'yes'
name 'umwelt_plus'
description 'Eisenach RP Umwelt Plus v24 (SQL): Pfand, Sammeln, Recyclinghof, Sperrmuell, Stadtputz, Muellmeldung, Menues dunkelblau-schwarz mit Orange, 100% Selfmade'
version '24.0.0'
shared_scripts { '@ox_lib/init.lua', 'config.lua' }
client_scripts { 'client.lua' }
server_scripts { '@oxmysql/lib/MySQL.lua', 'server.lua' }
dependencies { 'ox_lib', 'oxmysql', 'qbx_core', 'datenbank', 'menues', 'core' }
