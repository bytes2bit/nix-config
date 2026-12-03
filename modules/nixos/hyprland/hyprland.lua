-- Hyprland configuration. session.nix prepends `xkb` (keyboard layout from the
-- host's services.xserver.xkb.*).
-- Reference: https://wiki.hypr.land/configuring/ and the API stubs shipped
-- with Hyprland in share/hypr/stubs/hl.meta.lua.

hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })

hl.config({
    general = {
        gaps_in = 5,
        gaps_out = 10,
        -- A hairline edge, brighter on the focused window; the shadow does
        -- the rest, as on a Mac.
        border_size = 1,
        col = {
            active_border = "rgba(ffffff40)",
            inactive_border = "rgba(ffffff12)",
        },
        resize_on_border = true,
        layout = "dwindle",
    },

    decoration = {
        -- rounding_power 4 draws continuous (squircle) corners instead of
        -- circular ones, which needs a larger radius to look as round.
        rounding = 14,
        rounding_power = 4,
        -- Soft depth under every window, deeper under the focused one. Drawn
        -- only when a frame changes.
        shadow = {
            enabled = true,
            range = 30,
            render_power = 3,
            offset = { 0, 8 },
            color = "rgba(000000b0)",
            color_inactive = "rgba(00000060)",
        },
        -- Frosted glass for the bar, dock, launcher and notifications only
        -- (layer rules below); windows stay opaque. xray blurs just the
        -- wallpaper, which Hyprland blurs once and caches, so the glass costs
        -- next to nothing per frame instead of re-blurring what is behind it.
        blur = {
            enabled = true,
            size = 8,
            passes = 3,
            xray = true,
            new_optimizations = true,
            noise = 0.02,
            vibrancy = 0.3,
            popups = false,
            special = false,
        },
    },

    animations = { enabled = true },

    dwindle = { preserve_split = true },

    misc = {
        force_default_wallpaper = 0,
        disable_hyprland_logo = true,
        disable_splash_rendering = true,
        -- Links opened from other apps bring their browser window forward.
        focus_on_activate = true,
        mouse_move_enables_dpms = true,
        key_press_enables_dpms = true,
    },

    cursor = {
        inactive_timeout = 5,
        hide_on_key_press = true,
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
        touchpad = {
            natural_scroll = true,
            disable_while_typing = true,
            tap_to_click = true,
            -- Two-finger click is a right click, wherever it lands.
            clickfinger_behavior = true,
        },
    },
})

-- Motion follows springs, like macOS: windows and workspaces settle in about
-- a third of a second with no visible bounce, and an animation interrupted
-- midway keeps its momentum instead of restarting. Openings get a slightly
-- livelier spring; closings and fades are short Bézier curves. Nothing
-- animates while idle (no border or gradient loops).
-- Damping is the raw coefficient: critical damping is 2 * sqrt(stiffness).
hl.curve("settle", { type = "spring", mass = 1, stiffness = 170, damping = 24 })
hl.curve("pop", { type = "spring", mass = 1, stiffness = 260, damping = 27 })
hl.curve("out", { type = "bezier", points = { { 0.23, 1 }, { 0.32, 1 } } })
hl.animation({ leaf = "global", enabled = true, speed = 3, bezier = "out" })
hl.animation({ leaf = "windowsIn", enabled = true, speed = 4, spring = "pop", style = "popin 85%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 1.5, bezier = "out", style = "popin 90%" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 4, spring = "settle" })
hl.animation({ leaf = "fade", enabled = true, speed = 2, bezier = "out" })
hl.animation({ leaf = "border", enabled = false })
hl.animation({ leaf = "layers", enabled = true, speed = 2, bezier = "out", style = "fade" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 4, spring = "settle", style = "slide" })
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 4, spring = "settle", style = "slidevert" })

-- Glass surfaces (see decoration.blur). ignore_alpha keeps the blur inside
-- their rounded shapes.
hl.layer_rule({
    name = "glass",
    match = { namespace = "^(waybar|launcher|notifications|nwg-dock)$" },
    blur = true,
    ignore_alpha = 0.3,
    xray = true,
})
hl.layer_rule({ name = "launcher-in", match = { namespace = "^launcher$" }, animation = "popin 94%" })
hl.layer_rule({ name = "notifications-in", match = { namespace = "^notifications$" }, animation = "slide right" })
hl.layer_rule({ name = "dock-in", match = { namespace = "^nwg-dock$" }, animation = "slide bottom" })

-- Three-finger horizontal swipe switches workspaces.
hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })

-- Apps ask to maximize themselves; tiling decides instead.
hl.window_rule({
    name = "suppress-maximize-events",
    match = { class = ".*" },
    suppress_event = "maximize",
})

-- Small tools (Wi-Fi, Bluetooth, volume) float in the middle of the screen.
hl.window_rule({
    name = "float-tools",
    match = { class = "^(tui\\.float|com\\.saivert\\.pwvucontrol)$" },
    float = true,
    size = { 900, 580 },
    center = true,
})

-- Firefox's picture-in-picture video stays on top on every workspace.
hl.window_rule({
    name = "pip",
    match = { title = "^Picture-in-Picture$" },
    float = true,
    pin = true,
    size = { 640, 360 },
    move = { "monitor_w-660", "monitor_h-380" },
})

-- Videos and presentations in fullscreen keep the screen awake.
hl.window_rule({
    name = "fullscreen-stays-awake",
    match = { class = ".*" },
    idle_inhibit = "fullscreen",
})

---------------------
---- KEYBINDINGS ----
---------------------

local mod = "SUPER"

-- Launch through UWSM so each app gets its own systemd scope.
local function app(cmd)
    return hl.dsp.exec_cmd("uwsm app -- " .. cmd)
end

-- Applications; Super+Space is the launcher, like Cmd+Space.
hl.bind(mod .. " + RETURN", app("ghostty"))
hl.bind(mod .. " + SPACE", hl.dsp.exec_cmd("fuzzel"))
hl.bind(mod .. " + B", app("firefox"))
hl.bind(mod .. " + C", app("zeditor"))
hl.bind(mod .. " + E", app("thunar"))
hl.bind(mod .. " + A", app("claude-desktop"))

-- Clipboard history, notifications
hl.bind(mod .. " + V", hl.dsp.exec_cmd("clipboard"))
hl.bind(mod .. " + N", hl.dsp.exec_cmd("makoctl dismiss --all"))
hl.bind(mod .. " + SHIFT + N", hl.dsp.exec_cmd("makoctl restore"))

-- Session; Super+Ctrl+Q locks, as Cmd+Ctrl+Q does on a Mac.
hl.bind(mod .. " + ESCAPE", hl.dsp.exec_cmd("loginctl lock-session"))
hl.bind(mod .. " + CTRL + Q", hl.dsp.exec_cmd("loginctl lock-session"))
hl.bind(mod .. " + SHIFT + ESCAPE", hl.dsp.exec_cmd("powermenu"))

-- Screenshots: saved to ~/Pictures/Screenshots and copied to the clipboard.
hl.bind("PRINT", hl.dsp.exec_cmd("screenshot region"))
hl.bind("SHIFT + PRINT", hl.dsp.exec_cmd("screenshot screen"))

-- Windows
hl.bind(mod .. " + Q", hl.dsp.window.close())
hl.bind(mod .. " + F", hl.dsp.window.fullscreen())
hl.bind(mod .. " + SHIFT + SPACE", hl.dsp.window.float({ action = "toggle" }))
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

-- Workspaces 1-10 (key 0 is workspace 10), the previous one, and a scratchpad
-- that slides over any workspace.
for i = 1, 10 do
    local key = i % 10
    hl.bind(mod .. " + " .. key, hl.dsp.focus({ workspace = i }))
    hl.bind(mod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end
hl.bind(mod .. " + TAB", hl.dsp.focus({ workspace = "previous" }))
hl.bind(mod .. " + S", hl.dsp.workspace.toggle_special("scratch"))
hl.bind(mod .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special:scratch" }))

-- Laptop keys show their level briefly (`osd`); they also work while locked.
local held = { locked = true, repeating = true }
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("osd volume-up"), held)
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("osd volume-down"), held)
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("osd volume-mute"), { locked = true })
hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd("osd mic-mute"), { locked = true })
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("osd brightness-up"), held)
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("osd brightness-down"), held)
