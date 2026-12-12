local vars = require("modules.vars")
local host_vars = require("modules.host-vars")

hl.monitor({
    output   = host_vars.primary,
    mode     = "preferred",
    position = "0x0",
    scale    = "auto",
})

-- Same numbering and names as the desktop so binds and window rules behave
-- the same; everything lands on the one panel.
hl.workspace_rule({
    workspace = "1",
    monitor = host_vars.primary,
    default_name = vars.workspace.browser,
    persistent = true,
})
hl.workspace_rule({
    workspace = "2",
    monitor = host_vars.primary,
    default_name = vars.workspace.discord,
    persistent = true
})
hl.workspace_rule({ workspace = "3", monitor = host_vars.primary })
hl.workspace_rule({ workspace = "4", monitor = host_vars.primary })
hl.workspace_rule({ workspace = "5", monitor = host_vars.primary })

hl.workspace_rule({
    workspace = "6",
    monitor = host_vars.primary,
    default_name = vars.workspace.terminal,
    default = true,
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

hl.workspace_rule({ workspace = "9", monitor = host_vars.primary, default_name = vars.workspace.alsa_scarlett, persistent = true, })
hl.workspace_rule({ workspace = "10", monitor = host_vars.primary, default_name = vars.workspace.ardour, persistent = true, })
