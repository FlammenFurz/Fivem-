fx_version 'cerulean'
game 'gta5'
lua54 'yes'
name 'stadt_dynamik'
description 'Eisenach RP Stadt-Dynamik v19 (SQL): Wetterwechsel und Vorhersage, Verkehrslage, dynamische Marktpreise mit Preisalarm, Stadtlage-Menues dunkelblau-schwarz mit Orange, 100% Selfmade'
version '19.0.0'
shared_scripts { '@ox_lib/init.lua', 'config.lua' }
client_scripts { 'client.lua' }
server_scripts { '@oxmysql/lib/MySQL.lua', 'server.lua' }
dependencies { 'ox_lib', 'oxmysql', 'qbx_core', 'datenbank', 'menues' }
