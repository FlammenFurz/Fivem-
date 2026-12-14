fx_version 'cerulean'
game 'gta5'
lua54 'yes'
name 'bank'
description 'Eisenach RP Bank (SQL): Konto, EC-Karte, PayPal, Klarna, Kredit, Schulden, Schufa, Rechnungen'
version '10.0.0'
shared_scripts { '@ox_lib/init.lua', 'config.lua' }
client_scripts { 'client.lua' }
server_scripts { '@oxmysql/lib/MySQL.lua', 'server.lua' }
dependencies { 'ox_lib', 'oxmysql', 'qbx_core', 'datenbank' }
