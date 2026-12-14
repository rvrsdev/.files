-- Machine-specific settings. Everything here is optional.
--
--   cp ~/.config/hypr/local.example.lua ~/.config/hypr/local.lua
--
-- local.lua is ignored by git and loaded before the rest of the config.
-- Uncomment and edit what you need, then check with: hyprctl configerrors

local home = os.getenv("HOME")

---------------------------------------------------------------------------
-- 0. Keyboard layout (default "us"), for example "pl", "de" or "fr"
---------------------------------------------------------------------------
-- KB_LAYOUT = "pl"

-- Several layouts, switched with Alt+Shift (the bar shows the active one):
-- KB_LAYOUT = "us,ru"
-- KB_OPTIONS = "grp:alt_shift_toggle"

---------------------------------------------------------------------------
-- 1. Monitors
-- List them with `hyprctl monitors`. Matching by description ("desc:...") is
-- more stable than by name, because HDMI-A-1 can become HDMI-A-2 after a reboot.
-- position is where the top-left corner of the screen sits in the combined
-- layout (in pixels, after scaling).
---------------------------------------------------------------------------
-- hl.monitor({
--     output   = "desc:Dell Inc. U2720Q ABC123",
--     mode     = "2560x1440@120",
--     position = "1920x0",
--     scale    = 1,
-- })

---------------------------------------------------------------------------
-- 2. Two GPUs (laptop with iGPU + NVIDIA)
-- AQ_DRM_DEVICES chooses which GPU renders the desktop; the first one is the
-- primary. The list is separated by ':' but the /dev/dri/by-path names contain
-- ':' too, so create symlinks first (the PCI addresses come from `ls -l /dev/dri/by-path/`):
--   ln -sf /dev/dri/by-path/pci-0000:66:00.0-card ~/.config/hypr/amd-card
--   ln -sf /dev/dri/by-path/pci-0000:01:00.0-card ~/.config/hypr/nvidia-card
-- AMD/Intel first saves battery, NVIDIA first gives more performance.
---------------------------------------------------------------------------
-- hl.env("AQ_DRM_DEVICES", home .. "/.config/hypr/amd-card:" .. home .. "/.config/hypr/nvidia-card")

---------------------------------------------------------------------------
-- 3. NVIDIA tweaks
---------------------------------------------------------------------------
-- Fixes a missing or flickering cursor on some NVIDIA setups (costs a little performance)
-- hl.config({ cursor = { no_hardware_cursors = true } })
-- Only when NVIDIA is the primary GPU:
-- hl.env("GBM_BACKEND", "nvidia-drm")
-- hl.env("__GLX_VENDOR_LIBRARY_NAME", "nvidia")
-- hl.env("LIBVA_DRIVER_NAME", "nvidia")

---------------------------------------------------------------------------
-- 4. Launcher that runs apps on the NVIDIA GPU (dual GPU laptops)
-- Same launcher, but every app started from it renders on NVIDIA.
-- LAUNCHER_THEME gives the normal Super+Space launcher a colored border and a
-- label (rofi/spotlight-amd.rasi says "AMD"; edit the file for Intel).
---------------------------------------------------------------------------
-- LAUNCHER_THEME = "spotlight-amd.rasi"
-- hl.bind("SUPER + ALT + SPACE", hl.dsp.exec_cmd(
--     "env __NV_PRIME_RENDER_OFFLOAD=1 __VK_LAYER_NV_optimus=NVIDIA_only __GLX_VENDOR_LIBRARY_NAME=nvidia "
--     .. "rofi -show drun -modi drun -theme ~/.config/rofi/spotlight-nvidia.rasi"))

---------------------------------------------------------------------------
-- 5. Extra programs at startup
---------------------------------------------------------------------------
-- hl.on("hyprland.start", function()
--     hl.exec_cmd("some-program &")
-- end)
