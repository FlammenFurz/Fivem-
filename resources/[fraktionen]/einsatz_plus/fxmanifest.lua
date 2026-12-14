fx_version 'cerulean'
game 'gta5'
lua54 'yes'
name 'einsatz_plus'
description 'Eisenach RP Einsatz Plus v15 (SQL): Feuerwehr/Rettung: Brandherde, Wasserstellen, Triage, Patientenakte, Einsatzplan'
version '15.0.0'
shared_scripts { '@ox_lib/init.lua', 'config.lua' }
client_scripts { 'client.lua' }
server_scripts { '@oxmysql/lib/MySQL.lua', 'server.lua' }
dependencies { 'ox_lib', 'oxmysql', 'qbx_core', 'datenbank', 'feuerwehr', 'rettungsdienst' }
