# Native Fish port of pokefetch() from diegoMalagrida/pocket-dots (home/.zshrc)
# Supports:
#   pokefetch            Animated sprite via kitten icat + Fastfetch (falls back to static)
#   pokefetch --static   Static official artwork (or set ELYSIUM_POKE_STATIC=1)
#   POKE_FIJO=<num>      Pin a specific Pokémon number for this terminal

function _poke_theme_pick
    set -l tipo gif
    if set -q argv[1]
        set tipo $argv[1]
    end

    set -l rank "$HOME/.cache/pokepalette/rank-$tipo.txt"
    set -l estado "$HOME/.config/poke-theme/state"

    # Off switch ('poke-theme off'). No file = on.
    if test -r "$estado"
        set -l st (string trim < "$estado")
        if test "$st" = "off"
            return 1
        end
    end

    # Detect newest active theme source (Pywal -> Caelestia scheme -> Caelestia wallpaper path)
    set -l theme_src ""
    for candidate in \
        "$HOME/.cache/wal/colors.json" \
        "$HOME/.local/state/caelestia/scheme.json" \
        "$HOME/.local/state/caelestia/wallpaper/path.txt"
        if test -f "$candidate"
            set theme_src "$candidate"
            break
        end
    end

    # Rebuild ranking in background if missing or older than the active theme source
    if not test -s "$rank"; or begin; test -n "$theme_src"; and test "$theme_src" -nt "$rank"; end
        if test -s "$HOME/.cache/pokepalette/sprites.tsv"; and command -q poke-theme
            poke-theme rank -q >/dev/null 2>&1 &
        end
        if not test -s "$rank"
            return 1
        end
    end

    set -l mejores (head -n 40 "$rank" 2>/dev/null)

    set -l total (count $mejores)
    if test "$total" -eq 0
        return 1
    end

    # Bias towards the top matches: two rolls, pick the lower (matching upstream)
    set -l n (math "min($total, 40)")
    set -l a (random 1 $n)
    set -l b (random 1 $n)
    set -l i (math "min($a, $b)")
    set -l picked "$mejores[$i]"

    if test -f "$picked"
        echo "$picked"
        return 0
    end
    return 1
end

function pokefetch --description "Display wallpaper-matched animated Pokémon sprite + Fastfetch (Pocket-dots port)"
    set -l force_static 0
    if test "$ELYSIUM_POKE_STATIC" = "1"
        set force_static 1
    end
    for arg in $argv
        switch $arg
            case --static -s
                set force_static 1
            case --help -h
                echo "Usage: pokefetch [--static]"
                echo "  Env: ELYSIUM_POKE_STATIC=1   force static artwork"
                echo "       POKE_FIJO=<number>      pin a specific Pokémon dex number"
                return 0
        end
    end

    set -l adir "$HOME/.cache/pokeanim"
    set -l aart "$HOME/.cache/pokeart"
    set -l in_kitty 0
    if set -q KITTY_WINDOW_ID; and command -q kitten; and test -t 1
        set in_kitty 1
    end

    # === Preferred: ANIMATED Pokémon (Kitty image left + Fastfetch info right) ===
    set -l crisp_gifs $adir/.crisp/*.gif
    if test "$force_static" -eq 0; and test "$in_kitty" -eq 1; and begin; test (count $crisp_gifs) -gt 0; or set -q POKE_FIJO; end
        # Always pick randomly from pre-scaled crisp 234x216 sprites for instant launch + full crisp size.
        # Zero ffmpeg work and no redundant glob of raw GIFs at startup; ignores wallpaper color.
        set -l gif ""
        if set -q POKE_FIJO; and test -f "$adir/$POKE_FIJO.gif"
            set gif "$adir/$POKE_FIJO.gif"
        else if test (count $crisp_gifs) -gt 0
            set -l idx (random 1 (count $crisp_gifs))
            set gif "$crisp_gifs[$idx]"
        else
            set -l gifs $adir/*.gif
            set -l idx (random 1 (count $gifs))
            set gif "$gifs[$idx]"
        end

        # Strip CPU/GPU clock suffixes in-process (no sed fork) so info fits cleanly beside the sprite
        set -l il (fastfetch --logo none 2>/dev/null | string replace -r ' \([0-9]+\) @ [0-9.]+ GHz' '' | string replace -r ' @ [0-9.]+ GHz' '' | string replace -r ' \[(Integrated|Discrete)\]' '')
        set -l n (count $il)
        set -l indent 32
        set -l box_w 26
        set -l box_h (math "max(min($n - 1, 13), 10)")
        set -l name (path basename "$gif")
        set -l crisp "$adir/.crisp/$name"
        set -l play "$gif"
        if test -s "$crisp"
            set play "$crisp"
        else if command -q poke-crisp
            # Only reached when POKE_FIJO pins an uncached sprite or .crisp is empty
            poke-crisp "$gif" "$crisp" >/dev/null 2>&1
            if test -s "$crisp"
                set play "$crisp"
            end
        end

        # Render fetch text immediately before invoking kitten icat so the window is never blank
        printf "\033[2J\033[H\033[?7l"
        for ln in $il
            printf "%*s%s\n" $indent "" "$ln"
        end
        printf "\033[?7h"
        # Use --transfer-mode=file directly to skip terminal capability probing (identical GIF animation quality)
        kitten icat --stdin=no --transfer-mode=file --align center --place "$box_w"x"$box_h"@2x1 --loop -1 "$play" 2>/dev/null
        set -l end_row (math "max($n, $box_h + 2)")
        printf "\033[%d;1H" (math "$end_row + 1")
        return 0
    end

    # === Fallback: static official artwork ===
    set -l sprites $aart/*.png
    set -l sprite ""
    if test (count $sprites) -gt 0
        set -l cand ""
        if set -q POKE_FIJO; and test -f "$aart/$POKE_FIJO.png"
            set cand "$aart/$POKE_FIJO.png"
        end
        if test -n "$cand"; and tail -c 12 -- "$cand" 2>/dev/null | grep -qa IEND
            set sprite "$cand"
        end
        set -l tries 0
        while test -z "$sprite"; and test "$tries" -lt 10; and test (count $sprites) -gt 0
            set tries (math "$tries + 1")
            set -l idx (random 1 (count $sprites))
            if tail -c 12 -- "$sprites[$idx]" 2>/dev/null | grep -qa IEND
                set sprite "$sprites[$idx]"
            end
        end
    end

    if test -n "$sprite"
        if command -q chafa
            set -l logo (chafa --probe=off -c full --format symbols --symbols block+sextant+octant+half+quad+space --dither none -w 9 --size 40x24 "$sprite" 2>/dev/null | string collect)
            if test -n "$logo"
                fastfetch --logo-type data-raw --logo "$logo" --logo-padding-top 1
                return 0
            end
        else if test "$in_kitty" -eq 1
            # Crisp native Kitty static PNG fallback when chafa is not installed
            set -l il (fastfetch --logo none 2>/dev/null | sed -E 's/ \([0-9]+\) @ [0-9.]+ GHz//; s/ @ [0-9.]+ GHz//; s/ \[(Integrated|Discrete)\]//')
            set -l n (count $il)
            set -l indent 32
            set -l box_w 26
            set -l box_h (math "max(min($n - 1, 13), 10)")
            printf "\033[2J\033[H"
            printf "\033[?7l"
            for ln in $il
                printf "%*s%s\n" $indent "" "$ln"
            end
            printf "\033[?7h"
            kitten icat --stdin=no --align center --scale-up --place "$box_w"x"$box_h"@2x1 "$sprite" 2>/dev/null
            set -l end_row (math "max($n, $box_h + 2)")
            printf "\033[%d;1H" (math "$end_row + 1")
            return 0
        end
    end

    fastfetch
end
