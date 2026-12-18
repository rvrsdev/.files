-- Keyboard shortcuts. SUPER is the Windows / logo key.

-- Programs used by the shortcuts below: change them here to use other apps.
local terminal = "alacritty"
local browser  = "firefox"
local files    = "thunar"

-- Launcher theme. local.lua can set LAUNCHER_THEME (for example "spotlight-amd.rasi")
-- to get a launcher that shows which GPU it uses.
local launcher_theme = rawget(_G, "LAUNCHER_THEME") or "spotlight.rasi"

-- ── Apps ─────────────────────────────────────────────────────────────────────
hl.bind("SUPER + RETURN",        hl.dsp.exec_cmd(terminal))
hl.bind("SUPER + SPACE",         hl.dsp.exec_cmd("rofi -show drun -modi drun -theme ~/.config/rofi/" .. launcher_theme))
hl.bind("SUPER + B",             hl.dsp.exec_cmd(browser))
hl.bind("SUPER + E",             hl.dsp.exec_cmd(files))
hl.bind("SUPER + SHIFT + E",     hl.dsp.exec_cmd(terminal .. " -e yazi"))
hl.bind("SUPER + SHIFT + P",     hl.dsp.exec_cmd("hyprpicker -a"))   -- pick a color, hex copied to the clipboard
-- Clipboard history (filled by the wl-paste watchers started in autostart.lua)
hl.bind("SUPER + SHIFT + V",     hl.dsp.exec_cmd("bash -c 'cliphist list | rofi -dmenu -display-columns 2 -theme ~/.config/rofi/cliphist.rasi | cliphist decode | wl-copy'"))

-- ── Wallpaper ────────────────────────────────────────────────────────────────
hl.bind("SUPER + SHIFT + W",     hl.dsp.exec_cmd("~/.config/hypr/scripts/wallpaper.fish next"))
hl.bind("SUPER + ALT + W",       hl.dsp.exec_cmd("~/.config/hypr/scripts/wallpaper.fish toggle"))   -- static <-> animated

-- ── Screenshots ──────────────────────────────────────────────────────────────
-- Alt+S: select an area, it is copied at once and opens in the satty editor (no automatic save).
-- Alt+Shift+S: focused monitor, copied and saved to ~/Pictures/Screenshots without an editor.
hl.bind("SUPER + ALT + S",           hl.dsp.exec_cmd("~/.config/hypr/scripts/screenshot.fish region"))
hl.bind("SUPER + ALT + SHIFT + S",   hl.dsp.exec_cmd("~/.config/hypr/scripts/screenshot.fish screen"))
hl.bind("PRINT",                     hl.dsp.exec_cmd("~/.config/hypr/scripts/screenshot.fish region"))
hl.bind("SHIFT + PRINT",             hl.dsp.exec_cmd("~/.config/hypr/scripts/screenshot.fish screen"))

-- ── Window actions ───────────────────────────────────────────────────────────
hl.bind("SUPER + Q",             hl.dsp.window.close())
hl.bind("SUPER + F",             hl.dsp.window.fullscreen())
hl.bind("SUPER + V",             hl.dsp.window.float({ action = "toggle" }))
hl.bind("SUPER + P",             hl.dsp.window.pseudo())
hl.bind("SUPER + J",             hl.dsp.layout("togglesplit"))

-- ── System ───────────────────────────────────────────────────────────────────
hl.bind("SUPER + L",             hl.dsp.exec_cmd("hyprlock"))
hl.bind("SUPER + M",             hl.dsp.exec_cmd("~/.config/waybar/scripts/power-menu.sh"))
hl.bind("SUPER + N",             hl.dsp.exec_cmd("pkill -x hyprsunset || hyprsunset -t 5000"))   -- night light on/off
hl.bind("SUPER + C",             hl.dsp.exec_cmd("pkill -x waycalc || waycalc"))   -- calculator (result auto-copied)
hl.bind("SUPER + ALT + B",       hl.dsp.exec_cmd("pkill -x waybar || waybar &"))   -- toggle the bar

-- ── Focus and moving windows ─────────────────────────────────────────────────
hl.bind("SUPER + left",          hl.dsp.focus({ direction = "left"  }))
hl.bind("SUPER + right",         hl.dsp.focus({ direction = "right" }))
hl.bind("SUPER + up",            hl.dsp.focus({ direction = "up"    }))
hl.bind("SUPER + down",          hl.dsp.focus({ direction = "down"  }))

hl.bind("SUPER + SHIFT + left",  hl.dsp.window.move({ direction = "left"  }))
hl.bind("SUPER + SHIFT + right", hl.dsp.window.move({ direction = "right" }))
hl.bind("SUPER + SHIFT + up",    hl.dsp.window.move({ direction = "up"    }))
hl.bind("SUPER + SHIFT + down",  hl.dsp.window.move({ direction = "down"  }))

-- ALT+TAB cycles through windows, raises the window and moves the cursor to its center
local function cycle(prev)
    hl.dispatch(hl.dsp.window.cycle_next({ prev = prev }))
    hl.dispatch(hl.dsp.window.bring_to_top())
    local w = hl.get_active_window()
    if w ~= nil then
        hl.dispatch(hl.dsp.cursor.move({
            x = w.at.x + w.size.x / 2,
            y = w.at.y + w.size.y / 2,
        }))
    end
end
hl.bind("ALT + TAB",             function() cycle(false) end)
hl.bind("ALT + SHIFT + TAB",     function() cycle(true)  end)

-- ── Workspaces: SUPER+1..0 switch, SUPER+SHIFT+1..0 move the window ──────────
for i = 1, 10 do
    local key = i % 10
    hl.bind("SUPER + " .. key,         hl.dsp.focus({ workspace = i }))
    hl.bind("SUPER + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end

-- Scratchpad: a hidden workspace for windows you want out of the way
hl.bind("SUPER + S",             hl.dsp.workspace.toggle_special("magic"))
hl.bind("SUPER + SHIFT + S",     hl.dsp.window.move({ workspace = "special:magic" }))

-- ── Mouse ────────────────────────────────────────────────────────────────────
hl.bind("SUPER + mouse_down",    hl.dsp.focus({ workspace = "e+1" }))   -- scroll: next workspace
hl.bind("SUPER + mouse_up",      hl.dsp.focus({ workspace = "e-1" }))
hl.bind("SUPER + mouse:272",     hl.dsp.window.drag(),   { mouse = true })   -- left button: move window
hl.bind("SUPER + mouse:273",     hl.dsp.window.resize(), { mouse = true })   -- right button: resize

-- ── Multimedia keys (work on the lock screen too) ────────────────────────────
-- Volume and brightness show an on-screen display through swayosd
hl.bind("XF86AudioRaiseVolume",  hl.dsp.exec_cmd("swayosd-client --output-volume +1"),  { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume",  hl.dsp.exec_cmd("swayosd-client --output-volume -1"),  { locked = true, repeating = true })
hl.bind("XF86AudioMute",         hl.dsp.exec_cmd("swayosd-client --output-volume mute-toggle"), { locked = true })
hl.bind("XF86AudioMicMute",      hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), { locked = true })
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd("swayosd-client --brightness +1"),     { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("swayosd-client --brightness -1"),     { locked = true, repeating = true })
hl.bind("XF86AudioPlay",         hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioNext",         hl.dsp.exec_cmd("playerctl next"),       { locked = true })
hl.bind("XF86AudioPrev",         hl.dsp.exec_cmd("playerctl previous"),   { locked = true })
hl.bind("XF86AudioStop",         hl.dsp.exec_cmd("playerctl stop"),       { locked = true })
