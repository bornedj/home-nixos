local vars = require("modules.vars")
hl.window_rule({
    match = { class = vars.steam },
    workspace = "name:" .. vars.workspace.steam .. " silent"
})
