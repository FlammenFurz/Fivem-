fx_version '10.0.0'
game 'gta5'
lua54 'yes'
name 'menues'
description 'Eisenach RP Menues (SQL): Hauptmenue, Job, Fraktion, Handy, Bank, Haus, Fahrzeug, Admin, Emotes, Inventar - dunkles Blau-Schwarz mit Orange, eigenstaendig'
version '12.0.0'
shared_scripts { '@ox_lib/init.lua', 'config.lua' }
client_scripts { 'client.lua' }
server_scripts { '@oxmysql/lib/MySQL.lua', 'server.lua' }
dependencies { 'ox_lib', 'oxmysql', 'qbx_core', 'datenbank' }
ui_page 'html/index.html'
files { 'html/index.html', 'html/style.css', 'html/app.js' }
