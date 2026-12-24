-- Environment variables for every program started by Hyprland.
-- GPU related variables are not set here, see local.example.lua.

-- Cursor theme and size (macOS cursors, package: apple_cursor;
-- the white dark-mode variant is installed as "macOS-White")
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("XCURSOR_THEME", "macOS")
hl.env("HYPRCURSOR_THEME", "macOS")

-- Prefer Wayland, fall back to X11 when an app does not support it
hl.env("GDK_BACKEND", "wayland,x11,*")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("QT_WAYLAND_DISABLE_WINDOWDECORATION", "1")
hl.env("SDL_VIDEODRIVER", "wayland")

-- Qt theme engine, configured in hypr/hyprqt6engine.conf (package: hyprqt6engine)
hl.env("QT_QPA_PLATFORMTHEME", "hyprqt6engine")
