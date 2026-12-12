# acer-kbd-backlight

Keyboard backlight (RGB, Fn + numpad `-` / `+` / `*`) for the **Acer Aspire 7 A715-59G** on Ubuntu or CachyOS.

Not a stow package. `.stow-local-ignore` makes `stow` skip it.

## Fresh install

1. Install Ubuntu or CachyOS and clone this repo to `~/dotfiles`.
2. Make sure Secure Boot is off in the BIOS. The driver is not signed.
3. Install the driver:
   ```bash
   cd ~/dotfiles/acer-kbd-backlight && sudo ./install.sh
   ```
4. Reboot.
5. Check that the light works and Fn + numpad `-` / `+` / `*` change it.
6. Optional: install the color app from `~/personal/keyboard-backlight-gui`:
   ```bash
   cd ~/personal/keyboard-backlight-gui && sudo ./install.sh
   ```
   ```bash
   cd ~/personal && stow -t ~ keyboard-backlight-gui
   ```
   Then log out and back in.

If Fn + numpad does nothing after login, log out and back in once more.
The desktop only finds the keyboard light at login.

## Ubuntu vs CachyOS

`install.sh` picks the right steps by itself.

- Ubuntu: installs `dkms`, `git` and the headers for the running kernel with `apt`.
- CachyOS: installs `dkms`, `git`, `clang`, `lld`, `llvm` and headers for every installed kernel with `pacman`.
- CachyOS kernels are built with clang. `dkms-make.sh` checks the kernel's config and adds `LLVM=1` when needed.
- DKMS builds for every installed kernel with headers, so both `linux-cachyos` and `linux-cachyos-lts` entries in Limine work.
- Tested on CachyOS with Limine (kernels 7.3.5 and 6.18.60-lts). The bootloader doesn't matter: no kernel parameters or initramfs changes are needed.
- If a build fails, the error is in `/var/lib/dkms/tuxedo-drivers-acer/4.25.2/build/make.log`.
- The driver only sends `XF86KbdBrightnessUp/Down` and `XF86KbdLightOnOff`. Cinnamon handles these by itself; on i3 they must be bound (see the i3 config).

CachyOS runs very new kernels. If a kernel update breaks the build, try a newer TUXEDO release:

```bash
git ls-remote --tags https://gitlab.com/tuxedocomputers/development/packages/tuxedo-drivers.git
```

```bash
sudo TUXEDO_TAG=<newer tag> ./install.sh
```

## Why

- `acer-wmi` can't load on this laptop: the firmware has none of Acer's WMI GUIDs.
- The firmware exposes Clevo's control interface instead: ACPI `\_SB.DCHU` (`CLV0001`) with `_DSM` UUID `93f224e4-fbdc-4bbf-add6-db71bdc0afad`.
- That's what TUXEDO's `clevo_acpi` driver talks to. Keyboard LED command `0x67` (zones `0xF0`–`0xF3`, brightness `0xF4`) and hotkey events `0x81` / `0x82` / `0x9F` match.
- Hotkey events only reach the OS after the "enable events" command `0x46`, which the driver sends. Without it, Fn + numpad does nothing on Linux.

## What gets installed

- `tuxedo-drivers` at tag `v4.25.2_rc` (commit `07a681f`), with `allow-non-tuxedo.patch`. The patch only makes `tuxedo_keyboard` log instead of refusing on non-TUXEDO hardware.
- DKMS installs **only** `tuxedo_compatibility_check`, `tuxedo_keyboard` and `clevo_acpi` (`dkms.conf`). `clevo_wmi` and the fan and power modules are never installed.
- `/etc/modules-load.d/tuxedo-acer.conf` loads `clevo_acpi` at boot.
- `/etc/udev/rules.d/90-kbd-backlight-color.rules` sets the default color. Edit the `R G B` values there.
- Brightness is saved and restored by `systemd-backlight` automatically.

## Usage

```bash
sudo ./install.sh
```

`kbd-backlight.sh up | down | toggle` changes the brightness through UPower. Bind it to the `XF86KbdBrightnessUp/Down` and `XF86KbdLightOnOff` keys in your window manager.

```bash
sudo ./install.sh --uninstall
```

After installing, reboot, or log out and back in, so Cinnamon picks up the backlight for Fn + numpad.

Manual control:

```bash
echo 128 | sudo tee /sys/class/leds/rgb:kbd_backlight/brightness              # 0-255
echo "0 0 255" | sudo tee /sys/class/leds/rgb:kbd_backlight/multi_intensity   # R G B
```

## Don't

- Don't install TUXEDO's official `tuxedo-drivers` package (on CachyOS/AUR: `tuxedo-drivers-dkms`) or TUXEDO Control Center alongside this.
- Don't load `clevo_wmi` on this laptop.
