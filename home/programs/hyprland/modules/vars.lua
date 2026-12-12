local module = {}
-- programs
module.terminal    = "ghostty"
module.fileManager = "dolphin"
module.menu        = "hyprlauncher"
module.browser = "zen"
module.music = "cider-2"
module.discord = "discord"
module.steam = "steam"
module.ardour = "(?i)^ardour-[0-9].*$"
module.alsa_scarlett = "^(vu\\.b4\\.alsa-scarlett-gui|\\.alsa-scarlett-gui-wrapped)$"

-- workspace names
module.workspace = {
    browser = "browser",
    discord = module.discord,
    terminal = "terminal",
    steam = module.steam,
    music = "music",
    ardour = "ardour",
    alsa_scarlett = "alsa_scarlett",
}

-- MAIN MOD
module.mainMod = "SUPER" -- Sets "Windows" key as main modifier

return module
