#!/usr/bin/env bash
# Installer for these dotfiles.
#
# What it does:
#   1. (Arch based systems) installs the packages from packages.txt
#   2. links every config file from this repository into ~/.config
#      (existing files are moved to a backup folder first)
#   3. creates the folders the config expects and a starter hypr/local.lua
#   4. offers to set up a git identity if none is configured yet
#
# Usage: ./install.sh [--dry-run] [--no-packages] [--uninstall] [--help]
#   --dry-run      show what would happen, change nothing
#   --no-packages  only link the config files
#   --uninstall    remove the links and restore the newest backup
#
# Config files are linked one by one (not whole folders), so files the system
# creates at runtime (hypr/local.lua, hypr/hyprpaper.conf, fish_variables, ...)
# stay in ~/.config and never end up in this repository.

set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}"
BACKUP="$HOME/.config-backup-$(date +%Y%m%d-%H%M%S)"
OS_RELEASE="${OS_RELEASE:-/etc/os-release}"

# Folders (and single files) of this repository that belong in ~/.config
DIRS=(alacritty btop fastfetch fish fontconfig fcitx5 gtk-3.0 gtk-4.0 hypr micro nwg-look rofi satty swaync swayosd waybar xsettingsd zed)
FILES=(starship.toml)
# Copied only when missing, because apps rewrite them
COPY_ONCE=(mimeapps.list)

DRY_RUN=0
DO_PACKAGES=1
UNINSTALL=0
BACKED_UP=0

say()  { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33mwarning:\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[1;31merror:\033[0m %s\n' "$*" >&2; exit 1; }

# Run a command, or only print it with --dry-run
run() {
    if (( DRY_RUN )); then
        printf '  [dry-run] %s\n' "$*"
    else
        "$@"
    fi
}

# Ask a yes/no question (default no). Without a terminal the answer is no.
ask() {
    local answer
    [[ -t 0 ]] || return 1
    read -r -p "$1 [y/N] " answer
    [[ "$answer" =~ ^[Yy]$ ]]
}

usage() {
    sed -n '2,18p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
}

is_arch_based() {
    [[ -r "$OS_RELEASE" ]] || return 1
    # shellcheck disable=SC1090
    ( . "$OS_RELEASE"; [[ "${ID:-}" == "arch" || "${ID_LIKE:-}" == *arch* ]] )
}

# List the files of this repository that should be linked (paths relative to the repo)
list_files() {
    local item
    if git -C "$REPO" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
        # Only files tracked by git, so local or ignored files are never linked
        for item in "${DIRS[@]}" "${FILES[@]}"; do
            git -C "$REPO" ls-files -- "$item"
        done
    else
        for item in "${DIRS[@]}"; do
            [[ -d "$REPO/$item" ]] && (cd "$REPO" && find "$item" -type f)
        done
        for item in "${FILES[@]}"; do
            [[ -f "$REPO/$item" ]] && echo "$item"
        done
    fi
}

# ── Packages ──────────────────────────────────────────────────────────────────

declare -A SECTION

parse_packages() {
    local line sec=""
    while IFS= read -r line; do
        line="${line%%#*}"
        line="${line//[$'\t\r ']/}"
        [[ -z "$line" ]] && continue
        if [[ "$line" == \[*\] ]]; then
            sec="${line//[\[\]]/}"
            continue
        fi
        SECTION[$sec]+="$line"$'\n'
    done < "$REPO/packages.txt"
}

OFFICIAL=()
AUR=()

# Sort the entries of one section into "official repository" and "AUR" lists
resolve_section() {
    local entry candidate found
    while IFS= read -r entry; do
        [[ -z "$entry" ]] && continue
        found=0
        IFS='|' read -ra options <<< "$entry"
        for candidate in "${options[@]}"; do
            if pacman -Q "$candidate" >/dev/null 2>&1; then found=1; break; fi   # already installed
            if pacman -Si "$candidate" >/dev/null 2>&1; then OFFICIAL+=("$candidate"); found=1; break; fi
        done
        # Not in the official repositories: try the first name in the AUR
        (( found )) || AUR+=("${options[0]}")
    done <<< "${SECTION[$1]:-}"
}

aur_helper() {
    local h
    for h in paru yay; do
        command -v "$h" >/dev/null 2>&1 && { echo "$h"; return 0; }
    done
    return 1
}

bootstrap_paru() {
    local tmp
    say "Installing paru (AUR helper) from the AUR"
    run sudo pacman -S --needed base-devel git
    tmp="$(mktemp -d)"
    run git clone https://aur.archlinux.org/paru-bin.git "$tmp/paru-bin"
    if (( DRY_RUN )); then
        printf '  [dry-run] (cd %s/paru-bin && makepkg -si)\n' "$tmp"
    else
        (cd "$tmp/paru-bin" && makepkg -si)
    fi
}

install_packages() {
    # pacman -Si reads the local sync database: on a fresh system it is empty,
    # so every official package would be misclassified as an AUR package and
    # the install would fail confusingly later. Point it out up front.
    if ! pacman -Si bash >/dev/null 2>&1; then
        warn "The pacman sync database looks empty (pacman -Si fails)."
        warn "Run 'sudo pacman -Syu' first, or official packages cannot be"
        warn "told apart from AUR ones and the install will fail."
    fi
    parse_packages
    resolve_section core
    if ask "Install the NVIDIA helper (prime-run) for dual GPU laptops?"; then resolve_section nvidia; fi
    if ask "Install the extra desktop apps (thunar archive plugins)?"; then resolve_section extras; fi
    if ask "Install the desktop apps (Helium, Zed, Obsidian, Godot, Steam, Telegram, GIMP, mpv)?"; then resolve_section apps; fi
    if ask "Install the Japanese input method (fcitx5 + mozc, Ctrl+Space)?"; then resolve_section ime; fi

    if (( ${#OFFICIAL[@]} )); then
        say "Official packages to install: ${OFFICIAL[*]}"
        # pacman shows the full list and asks before it does anything
        run sudo pacman -S --needed "${OFFICIAL[@]}"
    fi

    if (( ${#AUR[@]} )); then
        say "Packages from the AUR: ${AUR[*]}"
        local helper
        if ! helper="$(aur_helper)"; then
            if ask "No AUR helper found. Install paru now?"; then
                bootstrap_paru
                helper=paru
            else
                warn "Skipping AUR packages. Install them yourself later: ${AUR[*]}"
                return 0
            fi
        fi
        run "$helper" -S --needed "${AUR[@]}"
    fi
}

# ── Linking ───────────────────────────────────────────────────────────────────

backup_path() {
    run mkdir -p "$BACKUP/$(dirname "$1")"
    run mv "$CONFIG/$1" "$BACKUP/$1"
    BACKED_UP=1
}

link_file() {
    local rel="$1" src="$REPO/$1" dst="$CONFIG/$1"
    if [[ -L "$dst" && "$(readlink -f "$dst")" == "$(readlink -f "$src")" ]]; then
        return 0   # already linked
    fi
    if [[ -e "$dst" || -L "$dst" ]]; then
        backup_path "$rel"
    fi
    run mkdir -p "$(dirname "$dst")"
    run ln -s "$src" "$dst"
}

link_all() {
    local d f count=0
    # An older install may have linked whole folders into the repository; replace those by real folders
    for d in "${DIRS[@]}"; do
        if [[ -L "$CONFIG/$d" ]]; then
            say "Replacing the folder link $CONFIG/$d by a real folder"
            run rm "$CONFIG/$d"
        fi
    done
    while IFS= read -r f; do
        [[ -z "$f" ]] && continue
        link_file "$f"
        count=$((count + 1))
    done < <(list_files)
    if (( DRY_RUN )); then
        say "Would link $count files into $CONFIG"
    else
        say "Linked $count files into $CONFIG"
    fi
    if (( BACKED_UP )); then
        if (( DRY_RUN )); then
            say "Existing files would be moved to $BACKUP"
        else
            say "Your old files were moved to $BACKUP"
        fi
    fi
    return 0
}

prepare_files() {
    local f
    # Make sure the scripts can be started
    for d in hypr/scripts waybar/scripts; do
        [[ -d "$REPO/$d" ]] && run chmod +x "$REPO/$d"/*
    done
    # Folders the config expects, plus a default wallpaper so the first login
    # is not a black screen (assets/wallpapers/wallpaper.jpg)
    run mkdir -p "$HOME/Pictures/Wallpapers" "$HOME/Pictures/Screenshots" "$HOME/Videos/Recordings"
    if [[ ! -e "$HOME/Pictures/Wallpapers"/* ]]; then
        run cp "$REPO/assets/wallpapers/wallpaper.jpg" "$HOME/Pictures/Wallpapers/"
    fi
    # Files that apps rewrite are copied once instead of linked
    for f in "${COPY_ONCE[@]}"; do
        if [[ ! -e "$CONFIG/$f" && -e "$REPO/$f" ]]; then
            run cp "$REPO/$f" "$CONFIG/$f"
        fi
    done
    # Starter file for machine specific settings (everything in it is commented out)
    if [[ ! -e "$CONFIG/hypr/local.lua" ]]; then
        run cp "$REPO/hypr/local.example.lua" "$CONFIG/hypr/local.lua"
    fi
}

# Point the syncthing sync listener at the tailscale address and turn off
# public discovery, relays and NAT traversal, so file sync only ever flows
# through the VPN. The web UI stays on 127.0.0.1. Safe to re-run.
configure_syncthing_tailnet() {
    if (( DRY_RUN )); then
        say "[dry-run] would bind syncthing to the tailscale address and disable relays"
        return 0
    fi
    local ip="" attempt
    for attempt in $(seq 1 15); do
        ip=$(tailscale ip -4 2>/dev/null | head -1 || true)
        [[ -n "$ip" ]] && break
        if (( attempt % 5 == 0 )); then
            say "waiting for tailscale (log in with: sudo tailscale up)"
        fi
        sleep 2
    done
    if [[ -z "$ip" ]]; then
        warn "No tailscale IP after 30 seconds - log in with 'sudo tailscale up' and re-run the installer."
        return 0
    fi
    python3 - "$ip" <<'PYEOF'
import json, pathlib, re, sys, urllib.request

ip = sys.argv[1]
base = "http://127.0.0.1:8384"
cfg = pathlib.Path.home() / ".local/state/syncthing/config.xml"
if not cfg.exists():
    cfg = pathlib.Path.home() / ".config/syncthing/config.xml"
key = re.search(r"<apikey>([^<]+)</apikey>", cfg.read_text()).group(1)

def call(path, payload=None):
    data = json.dumps(payload).encode() if payload is not None else None
    req = urllib.request.Request(base + path, data=data,
        method="PUT" if payload is not None else "GET",
        headers={"X-API-Key": key, "Content-Type": "application/json"})
    body = urllib.request.urlopen(req, timeout=15).read()
    return json.loads(body) if body else None

opt = call("/rest/config/options")
opt["listenAddresses"] = [f"tcp://{ip}:22000"]
opt["relaysEnabled"] = False
opt["globalAnnounceEnabled"] = False
opt["natEnabled"] = False
call("/rest/config/options", opt)
print(f"   syncthing now syncs only over tailscale (listener: {ip}:22000)")
PYEOF
}

enable_services() {
    command -v systemctl >/dev/null 2>&1 || return 0
    if ask "Enable NetworkManager and power-profiles-daemon now?"; then
        run sudo systemctl enable --now NetworkManager power-profiles-daemon
    fi
    # User service, no sudo needed. The bar button opens the web UI.
    if ask "Enable syncthing (file sync) now?"; then
        run systemctl --user enable --now syncthing.service
    fi
    # Login happens once by hand: 'tailscale up' prints a URL that works in
    # a browser on any device, and waits until the login is finished.
    if command -v tailscale >/dev/null 2>&1; then
        if ask "Enable tailscale (mesh VPN) now?"; then
            run sudo systemctl enable --now tailscaled
            if ! tailscale ip -4 >/dev/null 2>&1; then
                if ask "Log in to tailscale now (prints a link to open on any device)?"; then
                    run sudo tailscale up
                else
                    warn "Skipped. Log in later with: sudo tailscale up"
                fi
            fi
        fi
    fi
    # ufw drops unsolicited traffic by default; without these rules syncthing
    # peers cannot dial in and tailscale falls back to slow relays.
    if command -v ufw >/dev/null 2>&1 && ask "Open the firewall for tailscale and syncthing (ufw)?"; then
        run sudo ufw allow 41641/udp comment tailscale
        run sudo ufw allow in on tailscale0 comment tailscale
        run sudo ufw allow 22000/tcp comment syncthing
        run sudo ufw allow 22000/udp comment syncthing
        run sudo ufw allow 21027/udp comment syncthing-discovery
    fi
    # Keep file sync inside the VPN: the syncthing listener moves to the
    # tailscale address, public discovery and relays go off. Only when the
    # user service is running (the settings go through its web API).
    if systemctl --user is-active --quiet syncthing.service 2>/dev/null; then
        if ask "Confine syncthing to the tailscale network (recommended)?"; then
            configure_syncthing_tailnet || warn "Could not configure syncthing automatically - set the listen address to your tailscale IP in the web UI: http://127.0.0.1:8384"
        fi
    fi
    # fish is the shell the config is written for; without chsh the login
    # shell stays whatever the distro set (usually bash).
    if ! grep -q "$(command -v fish)" /etc/shells 2>/dev/null; then
        run bash -c "command -v fish | sudo tee -a /etc/shells >/dev/null"
    fi
    if [[ "$(getent passwd "$USER" | cut -d: -f7)" != "$(command -v fish)" ]]; then
        if ask "Make fish your login shell now?"; then
            run chsh -s "$(command -v fish)"
        fi
    fi
    # A display manager is not installed by packages.txt; without one the
    # Hyprland session has to be started from a TTY by hand.
    if ! command -v sddm >/dev/null 2>&1 && ! command -v greetd >/dev/null 2>&1 \
        && ! command -v ly >/dev/null 2>&1 && ! command -v lxdm >/dev/null 2>&1; then
        if ask "No display manager found. Install and enable SDDM now?"; then
            run sudo pacman -S --needed sddm
            run sudo systemctl enable sddm
        else
            warn "Without a display manager, start Hyprland from a TTY with: start-hyprland"
        fi
    fi
}

# ── Git ───────────────────────────────────────────────────────────────────────

# A fresh system cannot commit until user.name and user.email are set.
# Offers to set them interactively; never touches an existing identity.
setup_git() {
    command -v git >/dev/null 2>&1 || return 0
    local name email
    name="$(git config --global user.name 2>/dev/null || true)"
    email="$(git config --global user.email 2>/dev/null || true)"
    if [[ -n "$name" && -n "$email" ]]; then
        say "Git identity already configured: $name <$email>"
        return 0
    fi
    ask "Set up a git identity (user.name and user.email) now?" || return 0
    while [[ -z "$name" ]]; do
        read -r -p "Name (git user.name): " name
    done
    while [[ -z "$email" ]]; do
        read -r -p "Email (git user.email): " email
    done
    run git config --global user.name "$name"
    run git config --global user.email "$email"
    say "Git identity saved: $name <$email>"
}

# ── Waycalc ──────────────────────────────────────────────────────────────────

# The calculator (Super+C) is not packaged: install the prebuilt release
# binary into ~/.local/bin. Skipped when waycalc is already on the PATH.
install_waycalc() {
    command -v waycalc >/dev/null 2>&1 && return 0
    command -v curl >/dev/null 2>&1 || return 0
    if ask "Install waycalc (calculator, Super+C) from GitHub releases?"; then
        local bin="$HOME/.local/bin"
        run mkdir -p "$bin"
        run curl -fL --progress-bar -o "$bin/waycalc" \
            https://github.com/rvrsdev/waycalc/releases/download/0.2.0/waycalc
        run chmod +x "$bin/waycalc"
    fi
}

# ── SDDM theme ────────────────────────────────────────────────────────────────

# Copies the login theme into /usr/share/sddm/themes and selects it. The
# background is synced from the desktop wallpaper by sddm-background.fish.
install_sddm_theme() {
    command -v sddm >/dev/null 2>&1 || return 0
    [[ -d /usr/share/sddm/themes ]] || return 0
    if ask "Install the SDDM login theme (dark panel, wallpaper background)?"; then
        run sudo rm -rf /usr/share/sddm/themes/dotfiles
        run sudo cp -r "$REPO/sddm" /usr/share/sddm/themes/dotfiles
        run sudo mkdir -p /etc/sddm.conf.d
        run bash -c "printf '[Theme]\\nCurrent=dotfiles\\n' | sudo tee /etc/sddm.conf.d/10-theme.conf >/dev/null"
        # Default the login background to the current desktop wallpaper
        if [[ -f "$HOME/.local/state/hypr/current-wallpaper" ]]; then
            run bash -c "sudo cp \"\$(cat $HOME/.local/state/hypr/current-wallpaper)\" /usr/share/sddm/themes/dotfiles/background.jpg"
        else
            run bash -c "sudo cp \"$REPO/assets/wallpapers/wallpaper.jpg\" /usr/share/sddm/themes/dotfiles/background.jpg"
        fi
        say "Change the login background later with: ~/.config/hypr/scripts/sddm-background.fish"
    fi
}

# ── Uninstall ─────────────────────────────────────────────────────────────────

uninstall() {
    local f removed=0 newest
    while IFS= read -r f; do
        [[ -z "$f" ]] && continue
        if [[ -L "$CONFIG/$f" && "$(readlink -f "$CONFIG/$f")" == "$(readlink -f "$REPO/$f")" ]]; then
            run rm "$CONFIG/$f"
            removed=$((removed + 1))
        fi
    done < <(list_files)
    say "Removed $removed links"

    newest="$(find "$HOME" -maxdepth 1 -type d -name '.config-backup-*' 2>/dev/null | sort | tail -n 1)"
    if [[ -n "$newest" ]]; then
        if ask "Restore your old files from $newest?"; then
            # Copy back only files that do not exist now, never overwrite
            while IFS= read -r f; do
                if [[ ! -e "$CONFIG/$f" && ! -L "$CONFIG/$f" ]]; then
                    run mkdir -p "$(dirname "$CONFIG/$f")"
                    run cp -a "$newest/$f" "$CONFIG/$f"
                fi
            done < <(cd "$newest" && find . \( -type f -o -type l \) | sed 's|^\./||')
            say "Restored. The backup folder is still there: $newest"
        fi
    else
        say "No backup folder found, nothing to restore"
    fi
}

# ── Main ──────────────────────────────────────────────────────────────────────

for arg in "$@"; do
    case "$arg" in
        -n|--dry-run)  DRY_RUN=1 ;;
        --no-packages) DO_PACKAGES=0 ;;
        --uninstall)   UNINSTALL=1 ;;
        -h|--help)     usage; exit 0 ;;
        *)             die "unknown option: $arg (try --help)" ;;
    esac
done

(( EUID == 0 )) && die "do not run this as root; it asks for sudo when needed"
(( DRY_RUN )) && say "Dry run: nothing will be changed"

if [[ "$(readlink -f "$REPO")" == "$(readlink -f "$CONFIG")" ]]; then
    die "this repository is your ~/.config itself. Clone it somewhere else (for example ~/.files) and run the installer from there."
fi

if (( UNINSTALL )); then
    uninstall
    exit 0
fi

mkdir -p "$CONFIG"

if (( DO_PACKAGES )); then
    if is_arch_based; then
        install_packages
    else
        warn "Not an Arch based system: packages are not installed automatically."
        warn "Install the programs listed in packages.txt with your package manager."
    fi
fi

link_all
prepare_files
setup_git
install_waycalc
# enable_services first: on a fresh machine it may install SDDM, and the
# theme below is only offered when SDDM is actually present
if is_arch_based && (( DO_PACKAGES )); then enable_services; fi
install_sddm_theme

cat <<MSG

Done. Next steps:
  1. Put wallpapers (images, optionally videos) into ~/Pictures/Wallpapers
  2. Edit ~/.config/hypr/local.lua for your monitors, GPUs and keyboard layout
  3. Log out and start the "Hyprland" session
  4. Optional: make fish your login shell with: chsh -s "\$(command -v fish)"
Undo everything with: ./install.sh --uninstall
MSG
