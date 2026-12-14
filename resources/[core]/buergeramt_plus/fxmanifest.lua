fx_version 'cerulean'
game 'gta5'
lua54 'yes'
name 'buergeramt_plus'
description 'Eisenach RP Buergeramt Plus v21 (SQL): Personalausweis, Reisepass, Meldebescheinigung, Fuehrungszeugnis, Geburtsurkunde, Termine, Verlust, Dokument zeigen/pruefen, Notfallkontakt, Menues dunkelblau-schwarz mit Orange, 100% Selfmade'
version '21.0.0'
shared_scripts { '@ox_lib/init.lua', 'config.lua' }
client_scripts { 'client.lua' }
server_scripts { '@oxmysql/lib/MySQL.lua', 'server.lua' }
dependencies { 'ox_lib', 'oxmysql', 'qbx_core', 'datenbank', 'menues', 'core' }
