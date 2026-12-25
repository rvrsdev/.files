# Hyprland dotfiles

A dark, minimal [Hyprland](https://hypr.land) desktop for Arch based systems (made on CachyOS).
Text-only Waybar, a Spotlight-style launcher, a battery-saving eco mode, wallpapers (also animated ones),
a lock screen, screenshots with an editor and a Wi-Fi hotspot button. One installer sets everything up.

![Desktop](assets/screenshots/desktop.png)

The bar (left half, then right half):

![Waybar, left half](assets/screenshots/waybar-left.png)
![Waybar, right half](assets/screenshots/waybar-right.png)

<table>
  <tr>
    <td align="center" valign="top"><img src="assets/screenshots/launcher-amd.png" alt="Launcher on the AMD GPU"><br><sub>Launcher (apps run on the AMD GPU)</sub></td>
    <td align="center" valign="top"><img src="assets/screenshots/launcher-nvidia.png" alt="Launcher on the NVIDIA GPU"><br><sub>Launcher for the NVIDIA GPU (dual GPU laptops)</sub></td>
  </tr>
  <tr>
    <td align="center" valign="top"><img src="assets/screenshots/power-menu.png" alt="Power menu"><br><sub>Power menu</sub></td>
  </tr>
</table>

## Table of contents

- [Features](#features)
- [Requirements](#requirements)
- [Install](#install)
- [Keybinds](#keybinds)
- [Customize](#customize)
  - [Machine specific settings](#machine-specific-settings-confighyprlocallua)
  - [Apps used by the keybinds](#apps-used-by-the-keybinds)
  - [Clipboard history](#clipboard-history)
  - [Wallpapers](#wallpapers)
  - [Hotspot](#hotspot)
  - [Screen recording](#screen-recording)
  - [Passwordless sudo](#passwordless-sudo)
  - [Look](#look)
- [What is inside](#what-is-inside)
- [Troubleshooting](#troubleshooting)
- [License](#license)

## Features

- **Hyprland 0.57+ with the Lua config**, split into small files (`hypr/*.lua`) with comments.
- **Waybar** with CPU, GPU (AMD and NVIDIA, hidden when you have none), memory, volume, microphone, brightness,
  battery, network, updates, hotspot, screen recorder, a passwordless sudo toggle and a power menu. A compact
  10px text-only bar; the clock is 12-hour with the American date order.
- **Eco mode** for laptops: on battery it switches to the power-saver profile, drops the screen to about 60 Hz,
  turns off blur and animations, locks sooner and shows a static wallpaper. It switches back when you plug in.
- **The microphone follows the headphones** (`hypr/scripts/mic-watch.sh`): plugging a headset switches the
  default input to its mic (Bluetooth and USB headsets too), unplugging returns to the previous mic —
  with a notification on every change.
- **Wallpapers**: static images (hyprpaper) or animated videos (mpvpaper), switched with a key.
- **Launcher, clipboard history and power menu** in rofi.
- **Screenshots**: select an area (copied right away, then edit it in satty) or capture the focused monitor (copied and saved).
- **Hotspot** button that uses NetworkManager (no sudo).
- **Syncthing** file sync: starts with the session, a bar button opens the web UI.
- **Tailscale** mesh VPN: the service starts at boot, log in once with `tailscale up` (it prints a browser link).
- **Lock screen and idle handling** with hyprlock and hypridle.
- **Theme**: GitHub dark colors, adw-gtk3-dark for GTK with the monochrome YAMIS icons, macOS cursors,
  Breeze dark colors for Qt, Starship prompt in fish.
- **Flat and translucent**: no rounded corners anywhere (GTK apps included), and every floating surface —
  the bar, terminal, notifications, launcher — is black at 85% opacity.
- **Works on one or two GPUs** and any number of monitors. Machine specific settings live in one file, `hypr/local.lua`.

## Requirements

- **Hyprland 0.57 or newer.** Older versions use the old config format and will not load these files.
- **Arch, CachyOS, EndeavourOS or another Arch based distro** for the automatic install.
  On other distros the installer only links the config files; install the programs in
  [`packages.txt`](packages.txt) yourself (names may differ).
- A normal user with `sudo`. Do not run the installer as root.
- A display manager (SDDM, greetd, ly, ...). The installer offers to install and enable
  SDDM if none is found; without one, start Hyprland from a TTY with `start-hyprland`.

## Install

```sh
git clone https://github.com/rvrsdev/.files.git ~/.files
cd ~/.files
git switch custom
./install.sh
```

Do not clone it straight into `~/.config`: other programs keep data there, and this repository is public.

The installer:

1. installs the packages from `packages.txt` (pacman shows the list and asks first; AUR packages need paru or yay,
   and the installer can set up paru for you),
2. links the config files into `~/.config` (your old files are moved to `~/.config-backup-<date>`),
3. creates `~/Pictures/Wallpapers`, `~/Pictures/Screenshots` and a starter `~/.config/hypr/local.lua`,
4. offers to set up your git identity (name and email) if git does not have one yet.

Options:

| Option | What it does |
|---|---|
| `./install.sh --dry-run` | Show what would happen, change nothing |
| `./install.sh --no-packages` | Only link the config files |
| `./install.sh --uninstall` | Remove the links and restore your old files |

After the install:

1. **Required:** put some wallpapers (images, and optionally videos) into `~/Pictures/Wallpapers`. Without them hyprpaper shows a black screen. A default wallpaper is installed by the installer; add your own to replace it.
2. **Required:** open `~/.config/hypr/local.lua` and set your keyboard layout, monitors and GPUs (see [Customize](#customize)). On NVIDIA, also uncomment the cursor fix there.
3. Log out and start the **Hyprland** session from your login manager.

To update later: `cd ~/.files && git pull && ./install.sh --no-packages`.

## Keybinds

`Super` is the Windows / Command / Logo key.

| Key | Action |
|---|---|
| `Super + Return` | Terminal |
| `Super + Space` | Launcher |
| `Super + B` | Browser (Helium) |
| `Super + E` | File manager (Thunar) |
| `Super + Shift + V` | Clipboard history |
| `Super + Q` | Close window |
| `Super + F` | Fullscreen |
| `Super + V` | Toggle floating |
| `Super + P` / `Super + J` | Pseudo-tile / toggle split direction |
| `Super + L` | Lock screen |
| `Super + M` | Power menu |
| `Super + Shift + P` | Pick a color from the screen (hex value copied) |
| `Super + arrows` | Move focus |
| `Super + Shift + arrows` | Move window |
| `Super + 1`...`0` | Go to workspace 1...10 |
| `Super + Shift + 1`...`0` | Move window to workspace 1...10 |
| `Super + S` / `Super + Shift + S` | Show scratchpad / move window to it |
| `Alt + Tab` | Cycle windows |
| `Super + Mouse wheel` | Next / previous workspace |
| `Super + left button` / `right button` | Drag / resize a window |
| `Super + Shift + W` | Next wallpaper |
| `Super + Alt + W` | Switch between static and animated wallpaper |
| `Super + Alt + B` | Toggle the bar (Waybar slides in and out of the top edge) |
| `Super + Alt + S` | Screenshot of an area: copied to the clipboard at once, then opens the editor (nothing is saved unless you press `Ctrl+S`) |
| `Super + Alt + Shift + S` | Screenshot of the focused monitor: copied to the clipboard and saved automatically, no editor |
| `Print` / `Shift + Print` | Same two screenshots, if your keyboard has the key |
| `Super + N` | Toggle the night light (blue light filter, 5000 K) |
| `Super + C` | Calculator (waycalc; Enter copies the result, Esc closes) |
| Volume, brightness, mic and media keys | Work as expected; volume and brightness show an on-screen display |

Waybar: click the mic to mute it, scroll on it to change the volume, right click opens the input settings.
The sudo button turns passwordless sudo on or off (see [Passwordless sudo](#passwordless-sudo)).
The recorder button records the screen; right click opens the menu for regions and audio (see
[Screen recording](#screen-recording)).

## Customize

### Machine specific settings: `~/.config/hypr/local.lua`

This file is created by the installer from [`hypr/local.example.lua`](hypr/local.example.lua) and is ignored by git.
Everything in it is commented out; uncomment what you need:

- **Keyboard layout**: `KB_LAYOUT = "de"` (this fork defaults to `pl,ru`, switched with Alt+Shift;
  the bar shows the active one).
- **Monitors**: resolution, refresh rate, position and scale. List them with `hyprctl monitors`.
- **Two GPUs**: which GPU draws the desktop, and a launcher that runs apps on the NVIDIA GPU
  (`Super + Alt + Space`).
- **NVIDIA tweaks** such as the cursor fix.
- **Extra programs** to start with the session.

Check for mistakes after every change with `hyprctl configerrors`.

### Apps used by the keybinds

The terminal, browser and file manager are three variables at the top of
[`hypr/keybinds.lua`](hypr/keybinds.lua). Change them there.

### Clipboard history

Only the last 100 entries are kept, and anything bigger than 5 MiB (large images) is not stored.
Change the two numbers at the top of [`hypr/scripts/clipboard-store.sh`](hypr/scripts/clipboard-store.sh).
Clear the whole history with `cliphist wipe`. Note that everything you copy is stored, passwords included.
The clipboard itself survives closing the app you copied from (`wl-clip-persist` runs at startup).

### Wallpapers

Put images (`jpg`, `png`, `webp`) and videos (`mp4`, `mkv`, `webm`) in `~/Pictures/Wallpapers`.
The choice is remembered in `~/.local/state/hypr/`. Eco mode always uses a static image.

### Hotspot

Click the hotspot button in Waybar. The name and password are read from `~/.config/waybar/hotspot.conf`:

```
SSID=MyHotspot
PASSWORD=at-least-8-characters
```

If the file does not exist, a random password is created and shown once in a notification.
The hotspot never starts by itself. With a single Wi-Fi card your computer is disconnected from Wi-Fi
while the hotspot is on, so share an internet connection that comes from a cable.

### Screen recording

The recorder button in Waybar starts and stops a recording of the whole screen. Right click opens
a menu: record the whole screen or a region picked on screen, each with the microphone, the desktop
audio or no sound at all — `wf-recorder` takes a single audio source, so the microphone and the
desktop audio cannot be recorded together. Recordings land in `~/Videos/Recordings` as MP4, and a
notification shows the file name once the recording is saved.

### Passwordless sudo

The `sudo` button in Waybar turns passwordless sudo on or off. It works through a one-line file in
`/etc/sudoers.d` (`<user> ALL=(ALL:ALL) NOPASSWD: ALL`), which is checked with `visudo` before it is put
in place, so a broken rule can never lock you out of `sudo`.

Turning it on asks for your password once in the polkit dialog (or runs silently if you used `sudo`
recently); turning it off is silent, because passwordless sudo is still active at that moment. The button
only manages its own file — rules you added to `/etc/sudoers` yourself stay untouched.

### Look

GTK theme, icons, fonts and cursor are set with `nwg-look` and served to apps by `xsettingsd`
(started in `hypr/autostart.lua`); the values live in `xsettingsd/xsettingsd.conf` and
`gtk-*/settings.ini`. Qt apps follow `hypr/hyprqt6engine.conf`.
One font everywhere: JetBrainsMono Nerd Font — fontconfig maps `sans-serif`, `serif` and
`monospace` to it, and GTK, Qt and the terminal use it directly.
Notifications are dark acrylic: black translucent fill with a 1px white border, blurred
behind by Hyprland (`swaync/style.css` and the layer rules in `hypr/rules.lua`).
The login screen (SDDM) uses the theme in `sddm/`; sync its background with the desktop
wallpaper using `~/.config/hypr/scripts/sddm-background.fish`.
The prompt is configured in `starship.toml`, the terminal in `alacritty/`, colors of the launcher in `rofi/spotlight.rasi`.

Everything is flat and translucent. There are no rounded corners anywhere: the GTK theme is
flattened by `gtk-3.0/gtk.css` and `gtk-4.0/gtk.css`, and rofi, swaync, swayosd, hyprlock and
the SDDM panel simply do not set one. Every floating surface — the bar, the terminal
(`opacity = 0.85` in `alacritty/alacritty.toml`), notifications, the control center, rofi
windows, tooltips and tray menus — is black at 85% opacity, so the wallpaper shows through
all of it equally.
The cursor is macOS (`apple_cursor` from the AUR). The white dark-mode variant `macOS-White`
is installed too; pick it in `nwg-look` or with `hyprctl setcursor macOS-White 24`.
Animations are short and snappy (`hypr/looks.lua`), and workspaces 1–5 are persistent:
they always exist and always show in the bar.

The GTK icon theme is [YAMIS](https://bitbucket.org/dirn-typo/yet-another-monochrome-icon-set),
installed from the AUR by the installer (`yamis-icon-theme-git`). To pick another icon theme,
use `nwg-look`. Without an icon theme GTK apps show missing icons.

## What is inside

| Folder or file | What it is |
|---|---|
| `hypr/` | Hyprland config (`hyprland.lua` loads the other files), hypridle, hyprlock, and `scripts/` |
| `hypr/scripts/` | Wallpaper, power mode, screenshot, microphone and XWayland helpers |
| `waybar/` | Bar layout, style and the scripts behind the modules |
| `rofi/` | Launcher, clipboard and power menu themes |
| `alacritty/`, `fish/`, `starship.toml` | Terminal, shell and prompt |
| `gtk-3.0/`, `gtk-4.0/`, `xsettingsd/`, `nwg-look/`, `fontconfig/` | GTK, cursor and font settings, plus the square-corner overrides (`gtk.css`) |
| `swayosd/`, `satty/` | On-screen display and screenshot editor |
| `btop/`, `fastfetch/`, `micro/` | System monitor, system info and text editor |
| `zed/` | Zed editor settings — Ayu Dark theme and JetBrainsMono |
| `packages.txt`, `install.sh` | Package list and installer |
| `docs/` | Notes for system level setup (login screen, hibernate) |

## Troubleshooting

- **Hyprland shows an error bar or settings do not apply**: run `hyprctl configerrors`.
- **Black screen instead of a wallpaper**: `~/Pictures/Wallpapers` is empty, or hyprpaper is not installed.
- **Missing icons in GTK apps**: install an icon theme and select it in `nwg-look` (see [Look](#look)).
- **GTK apps look like default Adwaita (wrong theme or icons)**: the theme name in
  `xsettingsd/xsettingsd.conf` and `gtk-*/settings.ini` must match the folder name in
  `/usr/share/icons` exactly — the YAMIS package installs `yet-another-monochrome-icon-set`,
  not `YAMIS`. Also check that `xsettingsd` is running.
- **GTK text is too big or too small**: `gtk-3.0/settings.ini` contains `gtk-xft-dpi=117964`, tuned for the
  author's laptop screen. Delete that line, or set the value with `nwg-look`.
- **Hotspot: devices connect but get no IP address (169.254.x.x) or no internet**: a firewall blocks the hotspot.
  With `ufw`, allow DHCP, DNS and forwarding for your Wi-Fi interface (`wlan0` below) and the interface that has the
  internet (`enp3s0` below). Names come from `nmcli device status`:

  ```sh
  sudo ufw allow in on wlan0 to any port 67 proto udp
  sudo ufw allow in on wlan0 to any port 53
  sudo ufw route allow in on wlan0 out on enp3s0
  ```
- **Zed forgets model API keys after restarting**: Zed keeps them in the OS keychain, not in `zed/settings.json`.
  KDE's `ksecretd` provides the Secret Service but does not register the standard D-Bus activation name by default.
  Add `~/.local/share/dbus-1/services/org.freedesktop.secrets.service` with:

  ```ini
  [D-BUS Service]
  Name=org.freedesktop.secrets
  Exec=/usr/bin/ksecretd
  ```

  Then re-enter the key in Zed's provider settings. Alternatively, export `<PROVIDER>_API_KEY` (for example
  `OPENROUTER_API_KEY`) in the environment Zed starts from; env keys take precedence over stored ones.
- **Cursor invisible or flickering on NVIDIA**: uncomment the `no_hardware_cursors` line in `~/.config/hypr/local.lua`.
- **No Waybar module for brightness or battery**: the module hides itself on computers without a backlight or battery.
- **The sudo toggle shows an error instead of a password dialog**: the polkit agent is not running
  (`hyprpolkitagent`, started in `hypr/autostart.lua`).
- **Tailscale peers only connect through relays (DERP), or MagicDNS does not resolve**: two common causes.
  A firewall dropping UDP 41641 forces relays; allow it with `sudo ufw allow 41641/udp`. And on Arch based systems
  `/etc/resolv.conf` must be a symlink to the systemd-resolved stub or MagicDNS breaks when NetworkManager rewrites it
  (check with `ls -l /etc/resolv.conf`; fix with `sudo ln -sf /run/systemd/resolve/stub-resolv.conf /etc/resolv.conf`).
- **Hibernate, login screen scaling and other system level problems**: see [`docs/system-notes.md`](docs/system-notes.md).

This setup was built and tested on one laptop (CachyOS, AMD + NVIDIA). Problems on other hardware are expected, and
issues and pull requests are welcome.

## License

[MIT](LICENSE). Use it, change it, share it.
