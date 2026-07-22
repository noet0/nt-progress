fx_version 'cerulean'
game 'gta5'

author 'LNV'
description 'nt-progress - Bagimsiz (Standalone) Progress Bar | Opsiyonel ox_lib Uyumu'
version '1.4.0'

lua54 'yes'

-- NOT: Artik hicbir kaynaga sabit bagimliligi yoktur.
-- ox_lib kuruluysa (opsiyonel) client/main.lua bunu calisma aninda otomatik
-- algilar ve lib.progressBar / lib.progressCircle'i da yonlendirir.
-- ox_lib kurulu degilse tamamen kendi basina, sorunsuz calisir.

shared_scripts {
    'config.lua',
}

client_scripts {
    'client/anim.lua',
    'client/main.lua',
}

server_scripts {
    'server/main.lua',
}

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/style.css',
    'html/script.js',
    'locales/tr.json',
    'locales/en.json',
    'locales/de.json',
}

escrow_ignore {
    'config.lua',
    'client/anim.lua',
    'client/main.lua',
    'server/main.lua',
}