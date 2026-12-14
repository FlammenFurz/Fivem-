fx_version 'cerulean'
game 'gta5'
lua54 'yes'
name 'feuerwehr'
description 'Eisenach RP Feuerwehr (SQL): E57-Sirene nur Feuerwehr, Divera-24/7-Melder Feuerwehr+Rettung, Probealarm'
version '10.0.0'
shared_scripts { '@ox_lib/init.lua', 'config.lua' }
client_scripts { 'client.lua' }
server_scripts { '@oxmysql/lib/MySQL.lua', 'server.lua' }
dependencies { 'ox_lib', 'oxmysql', 'qbx_core', 'datenbank' }
ui_page 'html/index.html'
files { 'html/index.html' }
