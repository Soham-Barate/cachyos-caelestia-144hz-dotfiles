# Clean Fish configuration — Caelestia terminal overrides removed.
# Restores pocket-dots pokefetch strictly inside new interactive Kitty windows.

fish_add_path -g "$HOME/.local/bin"

if status is-interactive
    # Source cached tool init scripts (auto-regenerated when missing or when the binary updates)
    set -l __fish_init_cache "$HOME/.cache/fish"
    test -d "$__fish_init_cache"; or mkdir -p "$__fish_init_cache"

    for __tool_spec in \
        "zoxide|zoxide init fish" \
        "direnv|direnv hook fish" \
        "starship|starship init fish --print-full-init"
        set -l __parts (string split "|" -- "$__tool_spec")
        set -l __bin (command -s "$__parts[1]" 2>/dev/null)
        if test -n "$__bin"
            set -l __cache "$__fish_init_cache/$__parts[1].fish"
            if not test -s "$__cache"; or test "$__bin" -nt "$__cache"
                eval "$__parts[2]" > "$__cache.tmp" 2>/dev/null; and mv -f "$__cache.tmp" "$__cache"
            end
            test -s "$__cache"; and source "$__cache"
        end
    end

    command -q eza; and alias ls='eza --icons --group-directories-first -1'
end
