-- Hardware, 144Hz animation, black-glass Kitty, and wallpaper switcher overrides
-- for Acer ALG AL15G-52 (Intel UHD + NVIDIA RTX 3050).
-- Loaded at the end of ~/.config/hypr/hyprland.lua.

------------------
---- MONITORS ----
------------------

-- Internal laptop panel: 1920x1080 @ 144 Hz (Intel iGPU / eDP-1)
hl.monitor({
    output   = "eDP-1",
    mode     = "1920x1080@144",
    position = "0x0",
    scale    = 1,
})

-- Automatic layout for any external monitor (HDMI / DP)
hl.monitor({
    output   = "",
    mode     = "preferred",
    position = "auto",
    scale    = "auto",
})

-----------------------------------------
---- HYBRID GPU / QT / KDE ISOLATION ----
-----------------------------------------

-- Keep Hyprland session variables strictly inside Hyprland.
-- No AQ_DRM_DEVICES, WLR_*, GBM_BACKEND, or __GLX_VENDOR_LIBRARY_NAME overrides:
-- Aquamarine auto-selects Intel iGPU for eDP-1 and keeps NVIDIA RTX 3050 ready for offload/DP.
hl.env("QT_QPA_PLATFORMTHEME", "kde")
hl.env("HYPRCURSOR_SIZE", "18")
hl.env("MOZ_ENABLE_WAYLAND", "1")

hl.config({
    input = {
        touchpad = {
            natural_scroll       = true,
            tap_to_click         = true,
            tap_and_drag         = true,
            disable_while_typing = true,
            clickfinger_behavior = true,
        },
    },

    -- eDP-1 is driven by Intel UHD (i915), not NVIDIA; Hyprland documents that
    -- nvidia_anti_flicker can cause frame drops on lower-end/integrated GPUs.
    opengl = {
        nvidia_anti_flicker = false,
    },

    xwayland = {
        force_zero_scaling = true,
    },

    ecosystem = {
        no_donation_nag = true,
        no_update_news  = true,
    },

    -- Hyprland 0.57 frame scheduling improvement (verified 144.6 FPS, p95 7.16 ms)
    render = {
        new_render_scheduling = true,
    },

    -- Subtle Hyprland native blur enabled ONLY for Kitty (all other windows & Caelestia layers stay unblurred).
    decoration = {
        active_opacity     = 1.0,
        inactive_opacity   = 1.0,
        fullscreen_opacity = 1.0,
        blur = {
            enabled           = true,
            popups            = false,
            input_methods     = false,
            xray              = false,
            new_optimizations = true,
            size              = 6,
            passes            = 2,
        },
        shadow = {
            enabled = false,
        },
    },
})

-- Explicit blur = false layer rules for Caelestia and launcher surfaces
hl.layer_rule({ match = { namespace = "caelestia-drawers" },    blur = false })
hl.layer_rule({ match = { namespace = "caelestia-background" }, blur = false })
hl.layer_rule({ match = { namespace = "launcher" },             blur = false })
hl.layer_rule({ match = { namespace = "quickshell" },           blur = false })

-- Disable blur on all non-Kitty windows (Kitty re-enables below).
hl.window_rule({
    match   = { class = ".*" },
    no_blur = true,
})

-----------------------------------------
---- SNAPPY 144HZ BOUNCY ANIMATIONS  ----
-----------------------------------------
-- Speeds are in deciseconds (1.6 = 160 ms), synced natively to eDP-1's 144 Hz vblank.

hl.curve("snappyBounce", { type = "bezier", points = { { 0.16, 1.08 }, { 0.30, 1.00 } } })
hl.curve("fastOut",      { type = "bezier", points = { { 0.40, 0.00 }, { 0.85, 0.15 } } })
hl.curve("smoothInOut",  { type = "bezier", points = { { 0.22, 1.00 }, { 0.36, 1.00 } } })

hl.animation({ leaf = "windowsIn",        enabled = true, speed = 1.6, bezier = "snappyBounce", style = "popin 88%" })
hl.animation({ leaf = "windowsOut",       enabled = true, speed = 1.2, bezier = "fastOut",      style = "popin 92%" })
hl.animation({ leaf = "windowsMove",      enabled = true, speed = 1.8, bezier = "smoothInOut" })
hl.animation({ leaf = "workspaces",       enabled = true, speed = 1.7, bezier = "snappyBounce", style = "slide" })
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 1.6, bezier = "snappyBounce", style = "slidefadevert 15%" })
hl.animation({ leaf = "layersIn",         enabled = true, speed = 1.6, bezier = "snappyBounce", style = "slide" })
hl.animation({ leaf = "layersOut",        enabled = true, speed = 1.2, bezier = "fastOut",      style = "slide" })
hl.animation({ leaf = "fadeLayers",       enabled = true, speed = 1.4, bezier = "smoothInOut" })
hl.animation({ leaf = "fade",             enabled = true, speed = 1.5, bezier = "smoothInOut" })
hl.animation({ leaf = "fadeDim",          enabled = true, speed = 1.4, bezier = "smoothInOut" })
hl.animation({ leaf = "border",           enabled = true, speed = 1.8, bezier = "smoothInOut" })

-----------------------------------------
---- KITTY SUBTLE BLUR & 0.92 BG RULE  ----
-----------------------------------------
-- Let Kitty control its own 0.92 background_opacity so text, cursor, selection,
-- and foreground stay fully opaque while only the background blurs.
hl.window_rule({
    match   = { class = "kitty" },
    opacity = "1.0 override",
    opaque  = false,
    no_blur = false,
})

-- Float and center our on-demand wallpaper picker overlay
hl.window_rule({
    match  = { title = "Caelestia Wallpaper Picker" },
    float  = true,
    center = true,
    size   = "1100 680",
})

-----------------------------------------
---- WALLPAPER SWITCHER KEYBINDING   ----
-----------------------------------------
-- SUPER + SHIFT + W toggles the on-demand Quickshell thumbnail wallpaper picker.
hl.bind("SUPER + SHIFT + W", hl.dsp.exec_cmd(os.getenv("HOME") .. "/.local/bin/caelestia-wall-picker"))

----------------------------------------------
---- FIRST-BOOT SCHEME & WALLPAPER SEEDER ----
----------------------------------------------

hl.on("hyprland.start", function()
    hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP XDG_SESSION_TYPE XDG_SESSION_DESKTOP")
    hl.exec_cmd("systemctl --user import-environment WAYLAND_DISPLAY XDG_CURRENT_DESKTOP XDG_SESSION_TYPE XDG_SESSION_DESKTOP")
    hl.exec_cmd([[sh -c 'command -v caelestia >/dev/null 2>&1 || exit 0; state="${XDG_STATE_HOME:-$HOME/.local/state}/caelestia"; [ -f "$state/scheme.json" ] || caelestia scheme set -n caelestia; if [ ! -s "$state/wallpaper/path.txt" ] && [ -f "$HOME/Pictures/Wallpapers/dark-waves.jpg" ]; then sleep 2; caelestia wallpaper -f "$HOME/Pictures/Wallpapers/dark-waves.jpg"; fi']])
end)
