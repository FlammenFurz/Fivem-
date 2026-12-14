fx_version 'cerulean'
game 'gta5'
lua54 'yes'
name 'system_check'
description 'Eisenach RP Systemcheck v16 (SQL): Datenbank-Diagnose, Live-Test-Checkliste, Backup-Hinweise'
version '16.0.0'
shared_scripts { '@ox_lib/init.lua', 'config.lua' }
client_scripts { 'client.lua' }
server_scripts { '@oxmysql/lib/MySQL.lua', 'server.lua' }
dependencies { 'ox_lib', 'oxmysql', 'qbx_core', 'datenbank', 'admin' }
