fx_version 'cerulean'
game 'gta5'

author 'GitHub Copilot'
description 'FiveM door lock system with Discord role permissions and E keybind'
version '1.0.0'

shared_scripts {
    'config.lua',
    'shared/utils.lua'
}

client_scripts {
    'client.lua'
}

server_scripts {
    'server/helpers.lua',
    'server.lua'
}
