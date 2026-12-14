fx_version '1.2.0'
game 'gta5'
lua54 'yes'
name 'eisenach_behoerden'
description 'Eisenach RP Behoerden (SQL): Leitstelle/Anrufe, MDT-Menue, Beweise, Gericht, Haft'
version '1.2.0'
shared_scripts { '@ox_lib/init.lua', 'config.lua' }
client_scripts { 'client.lua' }
server_scripts { '@oxmysql/lib/MySQL.lua', 'server.lua' }
dependencies { 'ox_lib', 'oxmysql', 'qbx_core', 'eisenach_db' }
