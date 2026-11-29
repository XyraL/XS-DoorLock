fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'XS-DoorLock'
author 'XyraL'
description 'Door locks for Qbox and QBCore. Seven lock types, job, gang and civilian access, a door scanner and an admin console.'
version '1.0.1'

dependencies {
    'ox_lib',
    'oxmysql',
}

shared_scripts {
    '@ox_lib/init.lua',
    'config.lua',
    'locales/en.lua',
    'shared/locale.lua',
    'shared/locks.lua',
}

client_scripts {
    'bridge/framework.lua',
    'bridge/target.lua',
    'client/main.lua',
    'client/sounds.lua',
    'client/doors.lua',
    'client/devices.lua',
    'client/interact.lua',
    'client/picker.lua',
    'client/scanner.lua',
    'client/admin.lua',
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'bridge/framework.lua',
    'bridge/inventory.lua',
    'shared/validation.lua',
    'server/db.lua',
    'server/doors.lua',
    'server/access.lua',
    'server/keys.lua',
    'server/admin.lua',
    'server/main.lua',
}

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/css/*.css',
    'html/js/*.js',
    'html/vendor/leaflet/leaflet.js',
    'html/vendor/leaflet/leaflet.css',
    'html/vendor/leaflet/images/*.png',
    'html/assets/maps/tiles/*.webp',
}
