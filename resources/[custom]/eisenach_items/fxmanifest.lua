fx_version 'cerulean'
game 'gta5'
lua54 'yes'
name 'eisenach_items'
description 'Eisenach RP Items: alle Items mit Bildern aus SQL (/items)'
version '1.0.0'
shared_scripts { '@ox_lib/init.lua', 'config.lua' }
client_scripts { 'client.lua' }
server_scripts { '@oxmysql/lib/MySQL.lua', 'server.lua' }
dependencies { 'ox_lib', 'oxmysql', 'eisenach_db' }
ui_page 'html/index.html'
files { 'html/index.html', 'html/images/*.svg' }
