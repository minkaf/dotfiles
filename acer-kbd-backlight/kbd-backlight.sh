#!/usr/bin/env bash
# Usage: kbd-backlight.sh up | down | toggle   (brightness 0-255, via UPower)

kbd() {
    busctl call --system org.freedesktop.UPower /org/freedesktop/UPower/KbdBacklight \
        org.freedesktop.UPower.KbdBacklight "$@"
}

b=$(kbd GetBrightness | cut -d' ' -f2)

case "$1" in
    up)     b=$(( b + 26 > 255 ? 255 : b + 26 )) ;;
    down)   b=$(( b - 26 < 0 ? 0 : b - 26 )) ;;
    toggle) b=$(( b > 0 ? 0 : 128 )) ;;
esac

kbd SetBrightness i "$b"
