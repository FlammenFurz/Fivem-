fx_version 'cerulean'
game 'gta5'
lua54 'yes'
name 'jobs_plus'
description 'Eisenach RP Jobs Plus v15 (SQL): Karriere/Aufstieg, Auftragsbrett, Crafting-Baum, Firmenvertraege, Dienstplan, Befoerderung'
version '15.0.0'
shared_scripts { '@ox_lib/init.lua', 'config.lua' }
client_scripts { 'client.lua' }
server_scripts { '@oxmysql/lib/MySQL.lua', 'server.lua' }
dependencies { 'ox_lib', 'oxmysql', 'qbx_core', 'datenbank', 'jobcenter' }
