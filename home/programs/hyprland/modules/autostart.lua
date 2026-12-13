local vars = require("modules.vars")

-- autostart
hl.on("hyprland.start", function ()
    hl.exec_cmd("qs")

    hl.exec_cmd(vars.terminal, {
        workspace = "name:" .. vars.workspace.terminal
    })

    -- fix tmux.conf not loading the stlying
    hl.exec_cmd("tmux source ~/.config/tmux/tmux.conf")
end)
