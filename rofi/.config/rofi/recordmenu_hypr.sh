#!/usr/bin/env bash
# Screen recording menu for Hyprland (gpu-screen-recorder), shown with rofi.
# Run it again while recording to stop.

if pkill -SIGINT -f '^gpu-screen-recorder'; then
    while pgrep -f '^gpu-screen-recorder' >/dev/null; do sleep 0.1; done
    pkill -RTMIN+8 waybar   # hide the bar indicator
    notify-send "Recording saved" "~/Videos"
    exit
fi

area="󰩭  Area"
screen="󰍹  Screen"
window="  Window"

none="󰝟  No audio"
desktop="󰕾  Desktop audio"
mic="  Mic audio"
both="󰕾  Desktop + Mic"

choice=$(printf '%s\n' "$area" "$screen" "$window" \
    | rofi -dmenu -sync -i -p "Record")

case "$choice" in
    "$area")   target=(-w region -region "$(slurp -f '%wx%h+%x+%y')") || exit ;;
    "$screen") target=(-w "$(hyprctl activeworkspace -j | jq -r .monitor)") ;;
    "$window")
        ws=$(hyprctl monitors -j | jq -c '[.[].activeWorkspace.id]')
        geo=$(hyprctl clients -j \
            | jq -r --argjson ws "$ws" '.[] | select(.workspace.id as $w | $ws | index($w))
                | "\(.at[0]),\(.at[1]) \(.size[0])x\(.size[1])"' \
            | slurp -r -f '%wx%h+%x+%y') || exit
        target=(-w region -region "$geo") ;;
    *) exit ;;
esac

choice=$(printf '%s\n' "$none" "$desktop" "$mic" "$both" \
    | rofi -dmenu -sync -i -p "Audio")

case "$choice" in
    "$none")    audio=() ;;
    "$desktop") audio=(-a default_output) ;;
    "$mic")     audio=(-a default_input) ;;
    "$both")    audio=(-a "default_output|default_input") ;;
    *) exit ;;
esac

mkdir -p ~/Videos
gpu-screen-recorder "${target[@]}" "${audio[@]}" -f 60 \
    -o ~/Videos/"$(date +%F_%H-%M-%S)".mp4 &
sleep 0.5
pkill -RTMIN+8 waybar   # show the bar indicator
