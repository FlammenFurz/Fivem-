fx_version 'cerulean'
game 'gta5'
lua54 'yes'
name 'eisenach_jobs'
description 'Eisenach RP Jobs (SQL, selfmade): Fraktionen per /fraktion, Jobcenter-Jobs direkt, Opel-Produktionskette, Dienst, Gehaelter, Boss'
version '1.3.0'
shared_scripts { '@ox_lib/init.lua', 'config.lua' }
client_scripts { 'client.lua' }
server_scripts { '@oxmysql/lib/MySQL.lua', 'server.lua' }
dependencies { 'ox_lib', 'oxmysql', 'qbx_core', 'eisenach_db' }
