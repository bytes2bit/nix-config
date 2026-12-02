-- Hyprland configuration. session.nix prepends `xkb` (keyboard layout from the
-- host's services.xserver.xkb.*) and `colors`.
-- Reference: https://wiki.hypr.land/configuring/ and the API stubs shipped
-- with Hyprland in share/hypr/stubs/hl.meta.lua.

hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })

hl.config({
    general = {
        gaps_in = 3,
        gaps_out = 6,
        border_size = 2,
        col = {
            active_border = colors.accent,
            inactive_border = colors.inactive,
        },
        resize_on_border = true,
        layout = "dwindle",
    },

    decoration = {
        rounding = 6,
        shadow = { enabled = false },
        blur = { enabled = false },
    },

    animations = { enabled = false },

    dwindle = { preserve_split = true },

    misc = {
        force_default_wallpaper = 0,
        disable_hyprland_logo = true,
        disable_splash_rendering = true,
    },

    ecosystem = {
        no_update_news = true,
        no_donation_nag = true,
    },

    input = {
        kb_layout = xkb.layout,
        kb_variant = xkb.variant,
        kb_options = xkb.options,
        follow_mouse = 1,
        touchpad = { natural_scroll = true },
    },
})

-- Three-finger horizontal swipe switches workspaces.
hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })

-- Apps ask to maximize themselves; tiling decides instead.
hl.window_rule({
    name = "suppress-maximize-events",
    match = { class = ".*" },
    suppress_event = "maximize",
})

---------------------
---- KEYBINDINGS ----
---------------------

local mod = "SUPER"

-- Launch through UWSM so each app gets its own systemd scope.
local function app(cmd)
    return hl.dsp.exec_cmd("uwsm app -- " .. cmd)
end

-- Applications
hl.bind(mod .. " + RETURN", app("ghostty"))
hl.bind(mod .. " + SPACE", hl.dsp.exec_cmd("fuzzel"))
hl.bind(mod .. " + B", app("firefox"))
hl.bind(mod .. " + C", app("zeditor"))
hl.bind(mod .. " + E", app("thunar"))
hl.bind(mod .. " + A", app("claude-desktop"))

-- Session
hl.bind(mod .. " + ESCAPE", hl.dsp.exec_cmd("loginctl lock-session"))
hl.bind(mod .. " + SHIFT + ESCAPE", hl.dsp.exec_cmd("uwsm stop"))

-- Screenshots: saved to ~/Pictures/Screenshots and copied to the clipboard.
hl.bind("PRINT", hl.dsp.exec_cmd("screenshot region"))
hl.bind("SHIFT + PRINT", hl.dsp.exec_cmd("screenshot screen"))

-- Windows
hl.bind(mod .. " + Q", hl.dsp.window.close())
hl.bind(mod .. " + F", hl.dsp.window.fullscreen())
hl.bind(mod .. " + V", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mod .. " + T", hl.dsp.layout("togglesplit"))

local directions = {
    left = "left", right = "right", up = "up", down = "down",
    H = "left", L = "right", K = "up", J = "down",
}
for key, direction in pairs(directions) do
    hl.bind(mod .. " + " .. key, hl.dsp.focus({ direction = direction }))
    hl.bind(mod .. " + SHIFT + " .. key, hl.dsp.window.move({ direction = direction }))
end

hl.bind(mod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Workspaces 1-10 (key 0 is workspace 10)
for i = 1, 10 do
    local key = i % 10
    hl.bind(mod .. " + " .. key, hl.dsp.focus({ workspace = i }))
    hl.bind(mod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end

-- Laptop keys; these also work while the screen is locked.
local held = { locked = true, repeating = true }
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), held)
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), held)
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), { locked = true })
hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), { locked = true })
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%+"), held)
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%-"), held)
