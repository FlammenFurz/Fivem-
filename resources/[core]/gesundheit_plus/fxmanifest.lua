fx_version 'cerulean'
game 'gta5'
lua54 'yes'
name 'gesundheit_plus'
description 'Eisenach RP Gesundheit Plus v24 (SQL): Patienten-Anfrage/Warteschlange, Rettungsdienst-Spieler im Dienst behandelt, Leitstelle/Divera, Bezahlung Spielgeld Fraktion+Spieler, Menues dunkelblau-schwarz mit Orange, 100% Selfmade'
version '24.0.0'
shared_scripts { '@ox_lib/init.lua', 'config.lua' }
client_scripts { 'client.lua' }
server_scripts { '@oxmysql/lib/MySQL.lua', 'server.lua' }
dependencies { 'ox_lib', 'oxmysql', 'qbx_core', 'datenbank', 'menues', 'core' }
