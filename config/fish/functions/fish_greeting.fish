# Run pocket-dots pokefetch ONLY once per fresh interactive Kitty terminal.
# Using fish_greeting ensures:
#   - Kitty PTY and window dimensions are ready before kitten icat runs
#   - Non-interactive shells and `fish -c` commands never trigger it
#   - Konsole, SSH, VS Code/integrated terminals, and nested shells never trigger it
function fish_greeting
    if not status is-interactive
        return
    end
    if set -q KITTY_WINDOW_ID; and not set -q KONSOLE_VERSION; and not set -q KONSOLE_DBUS_SESSION; and not set -q SSH_CONNECTION; and not set -q SSH_TTY; and not set -q SSH_CLIENT; and not set -q VSCODE_INJECTION; and not set -q __POKEFETCH_SHOWN; and functions -q pokefetch
        set -gx __POKEFETCH_SHOWN 1
        pokefetch
    end
end
