fx_version 'cerulean'
game 'gta5'
lua54 'yes'
name 'polizei_plus'
description 'Eisenach RP Polizei Plus (SQL): Leitstelle 110, MDT-Akten, Kontrolle, Festnahme, Beweiskette, Kameras, Verfolgung, Streife, Panikknopf'
version '14.0.0'
shared_scripts { '@ox_lib/init.lua', 'config.lua' }
client_scripts { 'client.lua' }
server_scripts { '@oxmysql/lib/MySQL.lua', 'server.lua' }
dependencies { 'ox_lib', 'oxmysql', 'qbx_core', 'datenbank', 'polizei' }
