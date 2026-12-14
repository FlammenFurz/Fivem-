fx_version 'cerulean'
game 'gta5'
lua54 'yes'
name 'animationen'
description 'Eisenach RP Animationen (SQL): Emote-Menue /emote, eigene Kombinationen und Props je Fraktion/Job'
version '12.0.0'
shared_scripts { '@ox_lib/init.lua', 'config.lua' }
client_scripts { 'client.lua' }
server_scripts { '@oxmysql/lib/MySQL.lua', 'server.lua' }
dependencies { 'ox_lib', 'oxmysql', 'qbx_core', 'datenbank' }
files { 'blender/README.md' }
