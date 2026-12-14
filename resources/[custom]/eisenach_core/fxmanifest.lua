fx_version 'cerulean'
game 'gta5'
lua54 'yes'
name 'eisenach_core'
description 'Eisenach RP Core (SQL): Charakter, Geld, Beduerfnisse, HUD, Orte'
version '1.1.0'
shared_scripts { '@ox_lib/init.lua', 'config.lua' }
client_scripts { 'client.lua' }
server_scripts { '@oxmysql/lib/MySQL.lua', 'server.lua' }
dependencies { 'ox_lib', 'oxmysql', 'qbx_core', 'eisenach_db' }

ui_page 'html/index.html'
files { 'html/index.html' }
