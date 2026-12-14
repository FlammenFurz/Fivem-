fx_version 'cerulean'
game 'gta5'
lua54 'yes'
name 'unwetter_katastrophen'
description 'Eisenach RP Unwetter/Katastrophen v20 (SQL): Sturm, Orkan, Starkregen, Hagel, Gewitter, Schneechaos, Hochwasser, Erdrutsch, Waldbrand-Gefahr, Stromausfall, Warnstufen, Sirenen/Handy-Warnung, Einsaetze, Sperren, Schaeden, Evakuierung, Menues dunkelblau-schwarz mit Orange, 100% Selfmade'
version '20.0.0'
shared_scripts { '@ox_lib/init.lua', 'config.lua' }
client_scripts { 'client.lua' }
server_scripts { '@oxmysql/lib/MySQL.lua', 'server.lua' }
dependencies { 'ox_lib', 'oxmysql', 'qbx_core', 'datenbank', 'menues' }
