fx_version 'cerulean'
game 'gta5'
lua54 'yes'
name 'eisenach_maps'
description 'Eisenach RP Mapping (SQL): Props, Blips, Marker, Teleport-Innenraeume, Weihnachtsmarkt-Deko, eigene Blender-Modelle als Quelle'
version '12.0.0'
shared_scripts { '@ox_lib/init.lua', 'config.lua' }
client_scripts { 'client.lua' }
server_scripts { '@oxmysql/lib/MySQL.lua', 'server.lua' }
dependencies { 'ox_lib', 'oxmysql', 'qbx_core', 'datenbank' }
-- FiveM-Stream-Dateien (.ymap/.ydr/.ytyp) kommen nach Sollumz/CodeWalker-Export in stream/.
-- data_file 'DLC_ITYP_REQUEST' 'stream/eisenach_maps.ytyp'
files { 'stream/README.md', 'modelle/README.md' }
this_is_a_map 'yes'
