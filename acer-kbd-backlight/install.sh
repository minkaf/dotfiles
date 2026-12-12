#!/usr/bin/env bash
# Keyboard backlight driver for Acer Aspire A715-59G (Clevo CLV0001 interface).
# Builds TUXEDO's tuxedo-drivers with the TUXEDO-only check bypassed in
# tuxedo_keyboard, and installs ONLY tuxedo_compatibility_check,
# tuxedo_keyboard and clevo_acpi via DKMS.
#
# Works on Ubuntu/Debian (apt) and CachyOS/Arch (pacman).
#
#   sudo ./install.sh              install / reinstall
#   sudo ./install.sh --uninstall  remove everything
#
# Newer kernel broke the build? Try a newer TUXEDO release:
#   sudo TUXEDO_TAG=<tag> ./install.sh
# (tags: git ls-remote --tags <UPSTREAM below>; skips the tested-commit check)
set -euo pipefail

NAME=tuxedo-drivers-acer
VER=4.25.2
UPSTREAM=https://gitlab.com/tuxedocomputers/development/packages/tuxedo-drivers.git
TESTED_TAG=v4.25.2_rc
TESTED_COMMIT=07a681fc52c4ae0c90991247c1c1d8a62740eda4
TAG="${TUXEDO_TAG:-$TESTED_TAG}"
HERE="$(cd "$(dirname "$0")" && pwd)"
DEST=/usr/src/$NAME-$VER
MODULES=(clevo_acpi tuxedo_keyboard tuxedo_compatibility_check)

if [[ $EUID -ne 0 ]]; then echo "Run with sudo." >&2; exit 1; fi

if [[ "${1:-}" == "--uninstall" ]]; then
    modprobe -r "${MODULES[@]}" 2>/dev/null || true
    dkms remove -m "$NAME" -v "$VER" --all 2>/dev/null || true
    rm -rf "$DEST" /etc/modules-load.d/tuxedo-acer.conf \
        /etc/udev/rules.d/90-kbd-backlight-color.rules
    depmod -a
    echo "Removed. Reboot to return to the original state."
    exit 0
fi

product="$(cat /sys/class/dmi/id/product_name 2>/dev/null || true)"
if [[ "$product" != "Aspire A715-59G" ]] || [[ ! -e /sys/bus/acpi/devices/CLV0001:00 ]]; then
    echo "This was only tested on an Acer Aspire A715-59G with the CLV0001 device." >&2
    echo "Found: '${product}'. Refusing to install." >&2
    exit 1
fi

install_deps() {
    if command -v apt-get >/dev/null; then
        apt-get install -y dkms git "linux-headers-$(uname -r)"
    elif command -v pacman >/dev/null; then
        # Headers for every installed kernel (linux-cachyos, linux-cachyos-lts, ...),
        # so DKMS can build for all of them. clang/lld/llvm: CachyOS kernels
        # are built with clang, so modules must be too.
        local pkgs=(dkms git clang lld llvm) d
        for d in /usr/lib/modules/*/; do
            [[ -f "$d/pkgbase" ]] && pkgs+=("$(cat "$d/pkgbase")-headers")
        done
        pacman -S --needed --noconfirm "${pkgs[@]}"
    else
        echo "Unsupported distro: need apt-get or pacman." >&2
        exit 1
    fi
}

install_deps

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

git clone --quiet --depth 1 --branch "$TAG" "$UPSTREAM" "$work/src"
if [[ -z "${TUXEDO_TAG:-}" ]]; then
    if [[ "$(git -C "$work/src" rev-parse HEAD)" != "$TESTED_COMMIT" ]]; then
        echo "Upstream tag $TAG no longer points to the tested commit. Aborting." >&2
        exit 1
    fi
else
    echo "Using TUXEDO_TAG=$TAG (untested version)."
fi
git -C "$work/src" apply "$HERE/allow-non-tuxedo.patch"
cp "$HERE/dkms.conf" "$HERE/dkms-make.sh" "$work/src/"
rm -rf "$work/src/.git"

# Unload any running copies so the DKMS ones take over.
rmmod "${MODULES[@]}" 2>/dev/null || true

dkms remove -m "$NAME" -v "$VER" --all 2>/dev/null || true
rm -rf "$DEST"
mkdir -p "$DEST"
cp -a "$work/src/." "$DEST/"
# Build for every kernel that has headers (e.g. linux-cachyos and
# linux-cachyos-lts), not just the running one, so any boot entry works.
for kdir in /usr/lib/modules/*/; do
    kver="$(basename "$kdir")"
    if [[ -d "$kdir/build" ]]; then
        dkms install -m "$NAME" -v "$VER" -k "$kver"
    fi
done

# clevo_acpi autoloads from the CLV0001 ACPI device; this is a fallback.
echo clevo_acpi > /etc/modules-load.d/tuxedo-acer.conf

# Default color when the driver loads ("R G B", 0-255). Brightness is
# saved/restored by systemd-backlight automatically.
if [[ ! -e /etc/udev/rules.d/90-kbd-backlight-color.rules ]]; then
    cat > /etc/udev/rules.d/90-kbd-backlight-color.rules <<'EOF'
SUBSYSTEM=="leds", KERNEL=="rgb:kbd_backlight", ATTR{multi_intensity}="255 255 255"
EOF
fi

modprobe clevo_acpi
echo "Installed. Loaded modules:"
lsmod | grep -E "^($(IFS='|'; echo "${MODULES[*]}")) "
