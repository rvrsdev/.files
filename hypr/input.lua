-- Keyboard, mouse and touchpad.

hl.config({
    input = {
        -- Keyboard layout. Set KB_LAYOUT in local.lua (for example "pl" or "de") to change it.
        -- Several layouts: KB_LAYOUT = "us,ru" together with KB_OPTIONS = "grp:alt_shift_toggle".
        -- This fork defaults to Polish, Russian and Japanese (JIS), switched with Alt+Shift;
        -- the bar shows the active one. Typing kana/kanji needs the fcitx5 + mozc IME.
        kb_layout    = rawget(_G, "KB_LAYOUT") or "pl,ru,jp",
        kb_variant   = "",
        kb_model     = "",
        kb_options   = rawget(_G, "KB_OPTIONS") or "grp:alt_shift_toggle",
        kb_rules     = "",

        follow_mouse = 1,       -- focus follows the mouse
        sensitivity  = 0,       -- -1.0 .. 1.0, 0 = no change
        force_no_accel = true,  -- flat pointer speed (no acceleration); set to false to get it back

        touchpad = {
            natural_scroll = true,
        },
    },
})

-- Three finger swipe left/right switches workspace
hl.gesture({
    fingers   = 3,
    direction = "horizontal",
    action    = "workspace",
})
