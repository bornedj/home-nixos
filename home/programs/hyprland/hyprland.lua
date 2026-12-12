local host_vars = require("modules.host-vars")
require("modules.host")
require("modules.rules")
require("modules.binds")
require("modules.autostart")
require("modules.session")
if host_vars.laptop then
    require("modules.laptop")
end
local colors = require("modules.colors")

debug.disable_logs = false;
debug.gl_debugging = true;

-- extremely basic config
hl.config({
    input = {
        follow_mouse = 1,
        focus_on_close = 2, -- most recently used active window

        sensitivity = host_vars.sensitivity
    },
    general = {
        gaps_in = 5,
        gaps_out = 7,
        layout = "scrolling",
        col = {
            inactive_border = colors.base16.base04,
            active_border = colors.base16.base00,
        }
    },
    decoration = {
        rounding = 12,
        rounding_power = 7,
        active_opacity = 0.98,
        inactive_opacity = 0.92,
        fullscreen_opacity = 1,
        blur = {
            enabled = true,
            size = 2,
        },
    },
    cursor = {
        default_monitor = host_vars.cursor_monitor,
    },
    misc = {
        disable_hyprland_logo = true,
        disable_splash_rendering = true,
        font_family = "Maple Mono NF"
    },
})
