fx_version 'cerulean'
game 'gta5'
lua54 'yes'
name 'eisenach_player'
description 'Eisenach RP Spieler (SQL, selfmade): Handy Taste I mit Marken/SIM/Klingelton, Charakter F5, Inventar F2, Handyladen, Bank, Shops'
version '1.2.0'
shared_scripts { '@ox_lib/init.lua', 'config.lua' }
client_scripts { 'client.lua' }
server_scripts { '@oxmysql/lib/MySQL.lua', 'server.lua' }
dependencies { 'ox_lib', 'oxmysql', 'qbx_core', 'eisenach_db' }

ui_page 'html/index.html'
files { 'html/index.html', 'html/images/*.svg' }
