-- Programs started once when Hyprland starts.
-- Machine-specific extras (for example keyboard RGB) belong in local.lua.

hl.on("hyprland.start", function()
    -- Make the Wayland session visible to systemd user services and portals
    hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP")
    hl.exec_cmd("systemctl --user import-environment WAYLAND_DISPLAY XDG_CURRENT_DESKTOP")
    hl.exec_cmd("systemctl --user start graphical-session.target")

    -- XSettings daemon: serves the GTK theme, icons and fonts from
    -- xsettingsd.conf to GTK apps (Thunar, file dialogs, tray menus)
    hl.exec_cmd("xsettingsd &")

    -- Idle handling: lock, then screen off. On laptops power-mode.fish restarts it
    -- with a shorter timeout config when eco mode is active.
    hl.exec_cmd("hypridle &")

    -- Graphical password prompts for apps that need admin rights
    hl.exec_cmd("/usr/lib/hyprpolkitagent/hyprpolkitagent &")

    -- Notification center and on-screen display for volume and brightness
    hl.exec_cmd("swaync &")
    hl.exec_cmd("swayosd-server -s ~/.config/swayosd/style.css --config ~/.config/swayosd/config.toml &")

    -- Wallpaper: wallpaper.fish writes hyprpaper.conf for the saved wallpaper,
    -- hyprpaper starts 2 seconds later (starting it earlier leaves a black screen),
    -- then `apply` shows the wallpaper (static image or animated video).
    hl.exec_cmd("~/.config/hypr/scripts/wallpaper.fish init && sleep 2 && hyprpaper &")
    hl.exec_cmd("~/.config/hypr/scripts/wallpaper.fish apply")

    -- Power mode (laptops): eco on battery, normal on AC. Does nothing on desktops.
    hl.exec_cmd("~/.config/hypr/scripts/power-mode.fish boot")
    hl.exec_cmd("~/.config/hypr/scripts/power-watch.fish &")

    -- Follow the headphones: headset mic when they are plugged in, internal
    -- mic when not, with a notification on every microphone change
    hl.exec_cmd("~/.config/hypr/scripts/mic-watch.sh &")

    -- Make the external monitor (if any) the primary screen for XWayland games
    hl.exec_cmd("~/.config/hypr/scripts/xwayland-primary.fish &")
    hl.exec_cmd("~/.config/hypr/scripts/xwayland-watch.fish &")

    -- Bar and network tray icon
    hl.exec_cmd("waybar &")
    hl.exec_cmd("nm-applet &")

    -- Clipboard history (shown with the clipboard keybind). clipboard-store.sh keeps it
    -- small: only the last 100 entries, and nothing bigger than 5 MiB.
    -- wl-clip-persist keeps the clipboard itself alive when the source app closes.
    hl.exec_cmd("wl-clip-persist --clipboard regular &")
    hl.exec_cmd("wl-paste --type text  --watch ~/.config/hypr/scripts/clipboard-store.sh &")
    hl.exec_cmd("wl-paste --type image --watch ~/.config/hypr/scripts/clipboard-store.sh &")

    -- Japanese input method (romaji -> kana/kanji), toggled with Ctrl+Space.
    -- Started only when fcitx5 is installed.
    hl.exec_cmd("command -v fcitx5 >/dev/null 2>&1 && fcitx5 -d --replace &")

    hl.exec_cmd("hyprctl setcursor macOS 24")
end)
