# CachyOS + Hyprland + Caelestia 144 Hz Dotfiles

Personal **CachyOS** + **Hyprland 0.57 (Lua)** + **Caelestia Shell (Quickshell)** dotfiles tuned for **locked ~142–144 FPS** on an **Acer ALG AL15G-52** (`i5-12450H`, Intel UHD ADL GT2 `i915`, RTX 3050 kept idle in `P8`, `1920×1080 @ 144 Hz`), while keeping **KDE Plasma** completely isolated and untouched.

Includes the **Pocket-dots Pokémon terminal** setup (native Fish + Kitty + Fastfetch + crisp nearest-neighbor animated sprites + wallpaper-matched selection).

---

## Highlights & Performance Tuning

- **No blur on Caelestia overlay layers:** `services/Colours.qml` and `hypr-user.lua` force `blur = false` on `caelestia-drawers`, `caelestia-background`, `launcher`, and `quickshell` — eliminating Hyprland's ~6.3–7.0 ms/frame full-screen Kawase blur stall on Intel UHD.
- **Solid opaque shell UI:** `appearance.transparency.enabled = false`, `border.smoothing = 0`, `ContentWindow.qml` `MultiEffect` shadow and full-screen offscreen layer removed, `WlrLayer.Overlay` enabled for drawers.
- **Warm `Loader` caching:** `modules/sidebar/Wrapper.qml` and `modules/dashboard/Wrapper.qml` keep loaded content warm while gating input (`enabled: root.visible`), notifications popup dismissal, progress timer, and `Audio.beatTracker`.
- **Dashboard 144 Hz fixes:**
  - `modules/dashboard/Content.qml`: fixed off-by-one tab loader binding (`>=`/`<=` → `index === view.currentIndex`) so the `Media` tab doesn't run `BackgroundShapes`, `CoverVisualiser`, and `LyricList` offscreen behind `Dash`.
  - `components/controls/CircularProgress.qml`: gated `waveProgAnim` on `root.visible && root.wavy && !root.wavePaused` with `paused: false` (stopped `QSGRenderThread` background burn and eliminated `setPaused()` log warnings).
  - `modules/dashboard/dash/Media.qml`: disabled continuous wavy sine-path tessellation (`wavy: false`) and continuous bongo-cat GIF decode (`playing: false`).
- **Clear frosted-blur Kitty only:** `background_opacity 0.0` with Hyprland native blur (`size = 6, passes = 2`) restricted solely to `class = "kitty"` (`no_blur = true` on all other windows). Text, cursor, and selection stay opaque.
- **Night light off:** `gammastep` autostart disabled in `hypr/hyprland/execs.lua` to prevent warm/yellowish evening tint.
- **Browser default:** `SUPER + W` launches `/usr/bin/google-chrome-stable`.
- **`SUPER + D` disabled:** `kbCommunicationWs = ""` in `hypr-vars.lua`.

### Measured Performance (`wp_presentation` hardware timestamps, `1920×1080 @ 144.002 Hz`)
- **Idle:** `144.0 FPS` (`6.94 ms`, `0/359` missed vblanks)
- **Workspace switch:** `144.0 FPS` (`6.94 ms`, `0/302` missed vblanks)
- **Dashboard stationary:** `142.8 FPS` (`7.00 ms`, `3/355` missed vblanks)
- **Dashboard open/close:** `141.6 FPS` (`7.06 ms`, `8/349` missed vblanks)
- **Sidebar / OSD / Session:** `142.1–143.5 FPS` (`2–5` missed vblanks per 2.1 s)
- **Kitty (clear frosted blur, `6×2`):** `139.2 FPS` stationary, `136.0 FPS` active output
- **RTX 3050:** stays cool in `P8` sleep (`~47–48°C`, `~6.9 W`, `0%` util)

---

## Repository Layout

```text
config/
  caelestia/            # shell.json, cli.json, hypr-vars.lua, hypr-user.lua, wallpaper-picker.qml
  hypr/                 # Caelestia Hyprland Lua config (gammastep autostart disabled)
  uwsm/env-hyprland     # Hyprland-only env (keeps KDE Plasma isolated)
  kitty/                # Plain frosted blur Kitty config + neutral pure-black palette
  fastfetch/            # Pocket-dots style Fastfetch config + Lugia ASCII logo
  fish/                 # Fish config, fish_greeting.fish, pokefetch.fish
  quickshell-overrides/ # Only the 10 modified QML files vs /etc/xdg/quickshell/caelestia/
local/
  bin/                  # caelestia-wall-picker, poke-crisp, poke-sprites, poke-theme
```

> **Note:** Wallpaper images, `~/.cache/pokeanim/` (1,025 GIFs), `~/.cache/pokeart/` (1,025 PNGs), backups, and runtime state (`~/.local/state/caelestia/`) are intentionally excluded.

---

## Keybindings

| Shortcut | Action |
|---|---|
| `SUPER + T` | Open Kitty (`kitty -1`) |
| `SUPER + W` | Open Google Chrome |
| `SUPER + SHIFT + W` | Toggle thumbnail wallpaper picker (`caelestia-wall-picker`) |
| `SUPER + D` | **Disabled** (was `special:communication` scratchpad) |

---

## Manual Deployment (No Blind Install Scripts)

1. Back up your existing configs first.
2. Copy the desired directories from `config/` into `~/.config/` and scripts from `local/bin/` into `~/.local/bin/` (`chmod +x ~/.local/bin/*`).
3. To apply the Quickshell overrides without touching `/etc/xdg/`:
   ```fish
   cp -a /etc/xdg/quickshell/caelestia ~/.config/quickshell/caelestia
   cp -a config/quickshell-overrides/* ~/.config/quickshell/caelestia/
   ```
4. For Pokémon sprites, run `poke-sprites` and `poke-theme rank`, and optionally pre-warm crisp nearest-neighbor sprites with `poke-crisp`.
5. Validate with `Hyprland --verify-config` and restart the shell with `qs -c caelestia kill; qs -c caelestia -n -d`.
