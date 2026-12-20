#!/usr/bin/env fish
# Sync the SDDM login background with the current desktop wallpaper.
#
# usage: sddm-background.fish [image-path]
#
# Reads the current wallpaper from ~/.local/state/hypr/current-wallpaper
# (written by wallpaper.fish) or takes a path as an argument, and copies it
# into the SDDM theme folder. Run it again after changing wallpapers.

set theme /usr/share/sddm/themes/dotfiles
test -d $theme; or begin
    echo "SDDM theme not installed (run install.sh first)" >&2
    exit 1
end

set wall $argv[1]
test -n "$wall"; or set wall (cat ~/.local/state/hypr/current-wallpaper 2>/dev/null)
if test -z "$wall"; or not test -f "$wall"
    echo "no wallpaper found: set one with Super+Shift+W, or pass a path" >&2
    exit 1
end

sudo cp "$wall" $theme/background.jpg
echo "SDDM background set to: $wall"
