local vars = require("modules.vars")

hl.window_rule({match = {class = vars.browser}, workspace = vars.workspace.browser})
hl.window_rule({match = {class = "com.mitchellh.ghostty"}, workspace = vars.workspace.terminal})
hl.window_rule({match = {class = vars.steam}, workspace = vars.workspace.steam .. " silent"})
hl.window_rule({match = {class = "cider"}, workspace = vars.workspace.music .. " silent"})
hl.window_rule({match = {class = vars.discord}, workspace = vars.workspace.discord .. " silent"})
hl.window_rule({
    match = {class = "cs2"},
    workspace = vars.workspace.steam,
    fullscreen = true,
    decorate = false,
})
hl.window_rule({
    match = {class = vars.ardour},
    workspace = "name:" .. vars.workspace.ardour,
    float = false,
})
hl.window_rule({
    match = {class = vars.alsa_scarlett},
    workspace = "name:" .. vars.workspace.alsa_scarlett,
})
