fx_version 'cerulean'
game 'gta5'
lua54 'yes'
name 'energie_plus'
description 'Eisenach RP Energie Plus v25 (SQL): Stadtwerke-Job, Strom/Wasser/Gas-Vertraege, Zaehlerstand, Abschlag, Solar, Stoerungen per Spieler-Job, Menues dunkelblau-schwarz mit Orange, 100% Selfmade'
version '25.0.0'
shared_scripts { '@ox_lib/init.lua', 'config.lua' }
client_scripts { 'client.lua' }
server_scripts { '@oxmysql/lib/MySQL.lua', 'server.lua' }
dependencies { 'ox_lib', 'oxmysql', 'qbx_core', 'datenbank', 'menues', 'core', 'inventar' }
