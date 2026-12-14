fx_version 'cerulean'
game 'gta5'
lua54 'yes'
name 'inventar'
description 'Eisenach RP Inventar v24: eigenes Menue F2, ox_inventory, Gewichtsbeschraenkung SQL, Rucksack/Tasche Bonus, Hotbar, Lager getrennt, 100% Selfmade'
version '24.0.0'
shared_scripts { '@ox_lib/init.lua', 'config.lua' }
client_scripts { 'client.lua' }
server_scripts { '@oxmysql/lib/MySQL.lua', 'server.lua' }
dependencies { 'ox_lib', 'oxmysql', 'qbx_core', 'datenbank', 'menues', 'core' }
