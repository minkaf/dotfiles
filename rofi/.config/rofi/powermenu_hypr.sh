#!/usr/bin/env bash
# Power menu for i3, shown with rofi.

lock="  Lock"
logout="  Logout"
suspend="  Suspend"
reboot="  Reboot"
shutdown="  Shutdown"

choice=$(printf '%s\n' "$lock" "$logout" "$suspend" "$reboot" "$shutdown" \
    | rofi -dmenu -sync -i -p "Power")

case "$choice" in
    "$lock")     hyprlock ;;
    "$logout")   hyprctl dispatch 'hl.dsp.exit()' ;;
    "$suspend")  systemctl suspend ;;
    "$reboot")   systemctl reboot ;;
    "$shutdown") systemctl poweroff ;;
esac
