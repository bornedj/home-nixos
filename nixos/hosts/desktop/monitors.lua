local vars = require("modules.vars")
local host_vars = require("modules.host-vars")

-- sceptre monitor
hl.monitor({
    output   = host_vars.primary,
    mode     = "1920x1080@144",
    position = "0x0",
    scale    = "1",
})

-- benq horizontal
hl.monitor({
    output    = host_vars.secondary,
    mode      = "1920x1080@60",
    position  = "-2160x0",
    scale     = 1,
    transform = 1
})

-- workspaces
hl.workspace_rule({
    workspace = "1",
    monitor = host_vars.secondary,
    default = true, layout_opts = { direction = "down" },
    default_name = vars.workspace.browser,
    persistent = true,
})
hl.workspace_rule({
    workspace = "2",
    monitor = host_vars.secondary,
    layout_opts = { direction = "down" },
    default_name = vars.workspace.discord,
    persistent = true
})
hl.workspace_rule({
    workspace = "3",
    monitor = host_vars.secondary,
    layout_opts = { direction = "down" }
})
hl.workspace_rule({
    workspace = "4",
    monitor = host_vars.secondary,
    layout_opts = { direction = "down" }
})
hl.workspace_rule({
    workspace = "5",
    monitor = host_vars.secondary,
    layout_opts = { direction = "down" }
})

hl.workspace_rule({
    workspace = "6",
    monitor = host_vars.primary,
    default = true,
    default_name = vars.workspace.terminal,
    persistent = true
})
hl.workspace_rule({
    workspace = "7",
    monitor = host_vars.primary,
    default_name = vars.workspace.steam,
    persistent = true
})
hl.workspace_rule({
    workspace = "8",
    monitor = host_vars.primary,
    default_name = vars.workspace.music,
    persistent = true
})

hl.workspace_rule({ workspace = "9", monitor = host_vars.primary, default_name = vars.workspace.alsa_scarlett, persistent = true,})
hl.workspace_rule({ workspace = "10", monitor = host_vars.primary, default_name = vars.workspace.ardour, persistent = true })

-- Pins sit here, not in rules.lua, because a single-monitor host has no
-- secondary output to name.
hl.window_rule({match = {class = vars.browser}, monitor = host_vars.secondary})
hl.window_rule({match = {class = vars.discord}, monitor = host_vars.secondary})
hl.window_rule({match = {class = "com.mitchellh.ghostty"}, monitor = host_vars.primary})
hl.window_rule({match = {class = vars.steam}, monitor = host_vars.primary})
hl.window_rule({match = {class = "cider"}, monitor = host_vars.primary})
hl.window_rule({match = {class = "cs2"}, monitor = host_vars.primary})
