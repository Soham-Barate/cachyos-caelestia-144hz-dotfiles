# Clean Fish configuration — Caelestia terminal overrides removed.
# Restores pocket-dots pokefetch strictly inside new interactive Kitty windows.

fish_add_path -g "$HOME/.local/bin"

if status is-interactive
    # Clean modern CLI tooling (no Caelestia sequences.txt or foot-only hooks)
    command -q zoxide; and zoxide init fish | source
    command -q direnv; and direnv hook fish | source
    command -q starship; and starship init fish | source
    command -q eza; and alias ls='eza --icons --group-directories-first -1'
end
