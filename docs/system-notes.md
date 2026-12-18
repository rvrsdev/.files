# System notes

Things that are **not** part of the dotfiles because they need root and depend on your hardware.
These are the author's notes for CachyOS with the Limine bootloader, btrfs and an NVIDIA laptop GPU.
Adapt them to your system and read every command before you run it.

## SDDM theme and background

The installer offers to copy the `sddm/` theme (dark panel with a 1px white border,
wallpaper background) into `/usr/share/sddm/themes/dotfiles` and select it through
`/etc/sddm.conf.d/10-theme.conf`.

The login background is a copy of the desktop wallpaper. Sync it after changing wallpapers:

```sh
~/.config/hypr/scripts/sddm-background.fish
```

It reads the current wallpaper from `~/.local/state/hypr/current-wallpaper` (or takes a
path as an argument) and copies it into the theme folder with sudo. Without a wallpaper
the login screen shows a plain dark background.

## Login screen (SDDM) is too big

On some systems the SDDM on-screen keyboard makes everything look huge. Turn it off:

```sh
sudo mkdir -p /etc/sddm.conf.d
printf '[General]\nInputMethod=\n' | sudo tee /etc/sddm.conf.d/99-no-vkb.conf
```

If it is still too big, set the DPI for the X11 greeter:

```sh
printf '[X11]\nServerArguments=-nolisten tcp -dpi 96\n' | sudo tee /etc/sddm.conf.d/98-dpi.conf
```

## Hibernate with a btrfs swapfile and an NVIDIA GPU

1. **Swapfile** at least as big as your RAM, on its own non-copy-on-write location:
   ```sh
   sudo btrfs subvolume create /swap
   sudo btrfs filesystem mkswapfile --size 32g /swap/swapfile
   sudo swapon /swap/swapfile
   ```
   Add `/swap/swapfile none swap defaults 0 0` to `/etc/fstab`. Do not shrink or recreate the file later:
   that changes the offset below.
2. **Kernel parameters** `resume=UUID=<uuid of the root filesystem>` and `resume_offset=<offset>`.
   The offset comes from:
   ```sh
   sudo btrfs inspect-internal map-swapfile -r /swap/swapfile
   ```
   Add both to the kernel command line of your bootloader and regenerate its config.
3. **NVIDIA services** that save and restore video memory:
   ```sh
   sudo systemctl enable nvidia-suspend.service nvidia-hibernate.service nvidia-resume.service
   ```
   and a file `/etc/modprobe.d/nvidia-power.conf` with `options nvidia NVreg_PreserveVideoMemoryAllocations=1`.
4. **If resuming fails with error -5**: the NVIDIA modules must not be loaded in the initramfs.
   Comment out the line `MODULES+=(nvidia nvidia_modeset nvidia_uvm nvidia_drm)` (on CachyOS it is in
   `/etc/mkinitcpio.conf.d/10-chwd.conf`) and rebuild the initramfs. On CachyOS with Limine use
   `sudo limine-mkinitcpio`, not plain `mkinitcpio -P`. A driver update may bring that line back.

A side effect: the NVIDIA module loads later, so a monitor connected to the NVIDIA GPU can flash
colors for a moment during boot. It is harmless.
