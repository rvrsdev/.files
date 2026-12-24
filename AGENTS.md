# AGENTS.md

Context for AI coding agents working in this repository.

## What this is

Personal dotfiles for a **Hyprland 0.57+ desktop on Arch based systems** (built on CachyOS).
Dark, flat and translucent: GitHub Dark colors, JetBrainsMono Nerd Font everywhere,
no rounded corners, floating surfaces at 85% black opacity. One installer (`install.sh`)
sets everything up. The repository is **public** — never commit credentials or
machine-specific values.

`README.md` is the user-facing documentation (features, keybinds, troubleshooting).
When you change behavior, keep it in sync.

## Repository layout

| Path | Purpose |
|---|---|
| `hypr/` | Hyprland config in **Lua** (`hyprland.lua` only loads the other files), plus hypridle, hyprlock, hyprqt6engine, xdph configs |
| `hypr/scripts/` | Session helpers (fish/bash): wallpaper, power/eco mode, mic watch, screenshots, XWayland, clipboard store |
| `waybar/` | Bar: `config.jsonc` (module layout), `style.css`, `scripts/` (each module is a script printing JSON) |
| `rofi/` | Launcher, clipboard history and power menu themes (`spotlight*.rasi`) |
| `alacritty/`, `fish/`, `starship.toml` | Terminal, shell, prompt |
| `gtk-3.0/`, `gtk-4.0/`, `xsettingsd/`, `nwg-look/`, `fontconfig/` | GTK theme/fonts/cursors; `gtk.css` flattens rounded corners |
| `swaync/`, `swayosd/`, `satty/` | Notifications, volume/brightness OSD, screenshot editor |
| `btop/`, `fastfetch/`, `micro/` | System monitor, system info, text editor |
| `zed/` | Zed editor settings (no API keys here — they live in the OS keychain or env) |
| `sddm/` | Login screen theme (`Main.qml`, `theme.conf`) |
| `packages.txt` | Package list read by `install.sh` |
| `install.sh` | Installer: packages, config links, folders, SDDM theme, waycalc |
| `docs/system-notes.md` | Root-level setup notes (SDDM, hibernate with btrfs + NVIDIA) |

## Hyprland Lua config (important)

- Requires **Hyprland 0.57+ with the Lua config API** (`hl.*`). The old `.conf`
  format will not load. LSP stubs live in `/usr/share/hypr/stubs` (see `hypr/.luarc.json`).
- `hypr/hyprland.lua` is only a loader. Edit the individual files instead:
  `env` → *(optional)* `local` → `monitors` → `autostart` → `input` → `looks` → `keybinds` → `rules`.
- **Machine-specific settings belong in `hypr/local.lua`** (gitignored, created by the
  installer from `hypr/local.example.lua`). It is loaded early and can set globals that
  other files read with `rawget(_G, ...)`: `KB_LAYOUT`, `KB_OPTIONS`, `LAUNCHER_THEME`.
  If you add a new tunable, follow the same pattern and document it in `local.example.lua`.
- Do not hardcode monitors, GPU paths or keyboard layouts in the tracked files.

## Scripts

- `hypr/scripts/*.fish` and `waybar/scripts/*.sh` are plain scripts, no framework.
  Waybar modules must print a single JSON line (`{"text": ..., "tooltip": ..., "class": ...}`)
  and hide themselves (empty `text`) when the feature is unavailable.
- Scripts reference each other through `~/.config/...` paths, not repo-relative paths.

## packages.txt and install.sh

- `packages.txt`: one package per line, `#` comments, `a|b` means "use a if it exists,
  otherwise b". Sections: `[core]` (always), `[nvidia]`, `[extras]`, `[apps]`, `[ime]`
  (the last four are offered as yes/no questions). AUR packages need paru or yay —
  the installer can bootstrap paru.
- `install.sh` links files **one by one** into `~/.config` (never whole folders) so that
  runtime-generated files (`hypr/local.lua`, `hypr/hyprpaper.conf`, `fish_variables`, ...)
  stay in `~/.config` and never end up in this repository. Keep that behavior.
- Existing configs are backed up to `~/.config-backup-<date>`; `--uninstall` restores them.
- `mimeapps.list` is only copied when missing, because apps rewrite it.

## Secrets policy (keep it this way)

The repo is designed to contain no secrets. Respect these boundaries:

- `waybar/hotspot.conf` (hotspot SSID + password) — gitignored, auto-generated with a
  random password if missing.
- `hypr/local.lua`, `hypr/amd-card`, `hypr/nvidia-card`, `fish/fish_variables`,
  `fish/conf.d/*.fish` (personal snippets), `user-dirs.dirs`, micro backups — gitignored.
- Zed model API keys go in the OS keychain or `<PROVIDER>_API_KEY`, never in
  `zed/settings.json` (documented in README troubleshooting).
- `fastfetch/config.jsonc` *displays* hostname/local IP/MAC at runtime but stores no values.

Before committing, check that you are not adding real credentials, tokens, or
machine-identifying data. Placeholder examples in comments/docs are fine.

## Branches and remotes

- `custom` — the personal daily-driver branch (default working branch, ahead of `main`).
- `main` — mirrors the upstream releases; changes reach it through PRs.
- `feat/*` — feature branches; some track `upstream/main` to send PRs upstream.
- Remotes: `origin` = `rvrsdev/.files` (this repo), `upstream` = `rvrsdev/dotfiles`.

## Validation

There is no test suite. Validate changes with:

- Hyprland Lua: `hyprctl configerrors` (needs a running Hyprland session).
- Bash scripts: `bash -n <script>`.
- Fish scripts: `fish --no-execute <script>`.
- Installer: `./install.sh --dry-run` (prints actions without changing anything).
- JSON/JSONC/TOML configs: parse-check them (they are plain configs; trailing commas
  are only valid in JSONC files that allow comments, like `waybar/config.jsonc` and
  `zed/settings.json`).

## Gotchas

- `gtk-3.0/settings.ini` contains `gtk-xft-dpi=117964`, tuned to the author's laptop
  screen (documented in README troubleshooting) — do not "fix" it silently.
- The SDDM login background is a copy of the desktop wallpaper, synced by
  `hypr/scripts/sddm-background.fish` — it needs the theme installed under
  `/usr/share/sddm/themes/dotfiles`.
- Eco mode (`hypr/scripts/power-mode.fish`) swaps hypridle configs and screen modes;
  anything power-related should work through it, not around it.
- Icons: the GTK icon theme folder name must match exactly (`yet-another-monochrome-icon-set`),
  not the marketing name (YAMIS).
