fx_version 'cerulean'
game 'gta5'
lua54 'yes'
name 'menues'
description 'Eisenach RP Menues v17 (SQL): F1 Hauptmenue, alle Bereiche Polizei/Feuerwehr/Rettung/Gericht/Jobs/Handy/Bank/Haeuser/Fahrzeuge/Admin/Crime/Stadt/Freizeit/Inventar/Charakter, Suche, Favoriten, Verlauf, ox_target/E - dunkles Blau-Schwarz mit Orange, eigenstaendig'
version '17.0.0'
shared_scripts { '@ox_lib/init.lua', 'config.lua' }
client_scripts { 'client.lua' }
server_scripts { '@oxmysql/lib/MySQL.lua', 'server.lua' }
dependencies { 'ox_lib', 'oxmysql', 'qbx_core', 'datenbank' }
ui_page 'html/index.html'
files { 'html/index.html', 'html/style.css', 'html/app.js' }
