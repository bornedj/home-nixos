local vars = require("modules.vars")

local function appWorkspaceRule(class, workspace)
    hl.window_rule({
        match = { class = class },
        workspace = "name:" .. workspace .. " silent"
    })
end

appWorkspaceRule(vars.steam, vars.workspace.steam)
appWorkspaceRule(vars.ardour, vars.workspace.ardour)
appWorkspaceRule(vars.alsa_scarlett, vars.workspace.alsa_scarlett)
appWorkspaceRule(vars.discord, vars.workspace.discord)
