-- Window, workspace and layer rules; permissions.

-- Ignore "maximize" requests from apps (they would break the tiling layout)
hl.window_rule({
    name           = "suppress-maximize-events",
    match          = { class = ".*" },
    suppress_event = "maximize",
})

-- The hyprland-run helper window appears in the bottom left corner
hl.window_rule({
    name  = "move-hyprland-run",
    match = { class = "hyprland-run" },
    move  = "20 monitor_h-120",
    float = true,
})

-- Small utility windows float instead of being tiled
hl.window_rule({ name = "float-pavucontrol", match = { class = "^pavucontrol$"          }, float = true })
hl.window_rule({ name = "float-blueman",     match = { class = "^blueman-manager$"      }, float = true })
hl.window_rule({ name = "float-nm",          match = { class = "^nm-connection-editor$" }, float = true })

-- Permissions: only these programs may capture the screen or load plugins.
-- Screen sharing goes through xdg-desktop-portal-hyprland.
hl.config({ ecosystem = { enforce_permissions = true } })
hl.permission("/usr/(bin|local/bin)/hyprlock",                         "screencopy", "allow")
hl.permission("/usr/(bin|local/bin)/grim",                             "screencopy", "allow")
hl.permission("/usr/(bin|local/bin)/wf-recorder",                     "screencopy", "allow")
hl.permission("/usr/(bin|local/bin)/hyprpicker",                       "screencopy", "allow")
hl.permission("/usr/(lib|libexec|lib64)/xdg-desktop-portal-hyprland", "screencopy", "allow")
hl.permission("/usr/(bin|local/bin)/hyprpm",                           "plugin",     "allow")

-- Terminal: opaque while focused (1.0), a bit transparent without focus (0.85)
hl.window_rule({
    name    = "alacritty-opacity",
    match   = { class = "^Alacritty$" },
    opacity = "1.0 0.85",
})

-- No animations for the wallpaper layers
hl.layer_rule({ match = { namespace = "mpvpaper" }, no_anim = true })
hl.layer_rule({ match = { namespace = "hyprpaper" }, no_anim = true })

-- Waybar slides in and out of the top edge when toggled (Super+Alt+B),
-- instead of fading like the other layers
hl.layer_rule({ name = "waybar-slide", match = { namespace = "waybar" }, animation = "slide" })

-- Blur behind the notifications and the control center (acrylic look)
hl.layer_rule({ match = { namespace = "swaync-notification-window" }, blur = true })
hl.layer_rule({ match = { namespace = "swaync-control-center" }, blur = true })

-- ── Workspace rules ──────────────────────────────────────────────────────────

-- The first five workspaces always exist, even when empty (so they always show
-- in waybar and SUPER+1..5 always land on the same number)
for i = 1, 5 do
    hl.workspace_rule({ workspace = tostring(i), persistent = true })
end
