-- Look and feel: gaps, borders, blur, shadows and animations.

hl.config({
    general = {
        gaps_in  = 3,       -- gap between windows
        gaps_out = 0,       -- gap between windows and screen edge
        border_size = 1,

        -- Border colors: pastel gradient for the focused window, soft gray-lavender for the others
        col = {
            active_border   = "rgba(faf9f6aa)",
            inactive_border = "rgba(9399b2aa)",
        },

        resize_on_border = false,
        allow_tearing    = false,
        layout           = "dwindle",   -- tiling layout: each new window splits the focused one
    },

    decoration = {
        active_opacity   = 0.9,
        inactive_opacity = 0.75,  -- same translucency as the bar and the terminal

        shadow = {
            enabled      = true,
            range        = 4,
            render_power = 3,
            color        = 0xee1a1a1a,
        },

        -- Blur behind transparent windows (eco mode switches it off to save battery)
        blur = {
            enabled  = true,
            size     = 6,
            passes   = 3,
            vibrancy = 0.1696,
        },
    },

    animations = { enabled = true },
})

-- Animation curves (how fast an animation starts and ends)
hl.curve("easeOutQuint",   { type = "bezier", points = { { 0.23, 1 },    { 0.32, 1 }    } })
hl.curve("easeInOutCubic", { type = "bezier", points = { { 0.65, 0.05 }, { 0.36, 1 }    } })
hl.curve("linear",         { type = "bezier", points = { { 0, 0 },       { 1, 1 }       } })
hl.curve("almostLinear",   { type = "bezier", points = { { 0.5, 0.5 },   { 0.75, 1 }    } })
hl.curve("quick",          { type = "bezier", points = { { 0.15, 0 },    { 0.1, 1 }     } })
hl.curve("easy",           { type = "spring", mass = 1, stiffness = 120, dampening = 20 })

-- Animations. speed is in 100 ms units, bezier/spring pick one of the curves above.
-- Everything is kept short and snappy: quick attack, no lingering tails.
hl.animation({ leaf = "global",        enabled = true, speed = 5,    bezier = "default"       })
hl.animation({ leaf = "border",        enabled = true, speed = 2.5,  bezier = "easeOutQuint"  })
hl.animation({ leaf = "windows",       enabled = true, speed = 2.2,  spring = "easy"          })
hl.animation({ leaf = "windowsIn",     enabled = true, speed = 2.2,  spring = "easy",         style = "popin 87%" })
hl.animation({ leaf = "windowsOut",    enabled = true, speed = 1,    bezier = "linear",       style = "popin 87%" })
hl.animation({ leaf = "fadeIn",        enabled = true, speed = 1,    bezier = "almostLinear"  })
hl.animation({ leaf = "fadeOut",       enabled = true, speed = 0.8,  bezier = "almostLinear"  })
hl.animation({ leaf = "fade",          enabled = true, speed = 1.5,  bezier = "quick"         })
hl.animation({ leaf = "layers",        enabled = true, speed = 2,    bezier = "easeOutQuint"  })
hl.animation({ leaf = "layersIn",      enabled = true, speed = 2,    bezier = "easeOutQuint",  style = "fade" })
hl.animation({ leaf = "layersOut",     enabled = true, speed = 1,    bezier = "linear",        style = "fade" })
hl.animation({ leaf = "fadeLayersIn",  enabled = true, speed = 1,    bezier = "almostLinear"  })
hl.animation({ leaf = "fadeLayersOut", enabled = true, speed = 0.8,  bezier = "almostLinear"  })
hl.animation({ leaf = "workspaces",    enabled = true, speed = 1.2,  bezier = "almostLinear",  style = "fade" })
hl.animation({ leaf = "workspacesIn",  enabled = true, speed = 0.8,  bezier = "almostLinear",  style = "fade" })
hl.animation({ leaf = "workspacesOut", enabled = true, speed = 1.2,  bezier = "almostLinear",  style = "fade" })
hl.animation({ leaf = "zoomFactor",    enabled = true, speed = 4,    bezier = "quick"         })

-- Layout and misc settings
hl.config({
    dwindle = {
        preserve_split = true,   -- keep the split direction when windows are closed
    },
    master = {
        new_status = "master",
    },
    scrolling = {
        fullscreen_on_one_column = true,
    },
    misc = {
        force_default_wallpaper = 0,      -- no built-in anime wallpaper
        disable_hyprland_logo   = true,   -- hyprpaper / mpvpaper draw the wallpaper
    },
    render = {
        new_render_scheduling = false,
        direct_scanout = false,   -- fullscreen apps are still composited (avoids glitches with some GPUs)
    },
    cursor = {
        inactive_timeout = 5,   -- hide the cursor after 5 seconds without movement
    },
})
