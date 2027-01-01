-- User overrides for Caelestia Hyprland variables.
-- Kept separate from ~/.config/hypr/ so updates remain clean.
return {
    -- Apps matching installed / planned Caelestia setup
    terminal     = "/usr/bin/kitty -1",
    browser      = "/usr/bin/google-chrome-stable",
    editor       = "/usr/bin/kitty -1 -e micro",
    fileExplorer = "thunar",
    audioSettings = "pwvucontrol",

    -- Cursor matches KDE Plasma's current dconf/GTK setting so execs.lua's
    -- gsettings call does not alter KDE GTK cursor appearance.
    cursorTheme  = "breeze_cursors",
    cursorSize   = 18,

    -- Touchpad
    touchpadDisableTyping = true,
    touchpadScrollFactor  = 0.25,

    -- Balanced window edge gaps inside and outside apps
    windowGapsIn        = 6,
    windowGapsOut       = 8,
    singleWindowGapsOut = 10,

    -- Solid opaque UI / maximum 144Hz performance (no global blur, shadow, or 0.95 opacity)
    windowOpacity    = 1.0,
    blurEnabled      = false,
    blurPopups       = false,
    blurInputMethods = false,
    blurPasses       = 0,
    shadowEnabled    = false,

    -- Disable SUPER + D (special:communication scratchpad toggle)
    kbCommunicationWs = "",

    -- Keybind overrides: SUPER+Q opens Kitty, SUPER+C closes active window (replaces old bindings)
    kbTerminal             = "SUPER + Q",
    kbCloseWindow          = "SUPER + C",
    kbEditor               = "",
    kbClipboard            = "SUPER + B",
    kbToggleWindowFloating = "SUPER + V",

    -- Laptop-friendly sleep command (works cleanly without hibernate swap setup)
    sleepGestureCmd = "systemctl suspend",
}
