fx_version 'cerulean'
game 'gta5'
lua54 'yes'
name 'eisenach_extras'
description 'Eisenach RP fehlende Teile: ox_target, Stashes, Funk, Tuning, Rechnungen, Gangs, KI-NPCs (100% Selfmade, alles SQL)'
version '8.0.0'
shared_scripts { '@ox_lib/init.lua', 'config.lua' }
client_scripts { 'client.lua' }
server_scripts { '@oxmysql/lib/MySQL.lua', 'server.lua' }
dependencies { 'ox_lib', 'oxmysql', 'qbx_core', 'eisenach_db' }
ui_page 'html/index.html'
files { 'html/index.html' }
