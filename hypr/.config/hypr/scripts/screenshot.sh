#!/usr/bin/env bash
# Print: click a window or drag a region, save + clipboard (like i3's `maim -s`).
# Pressing Print again while the overlay is up does nothing.

pgrep -x slurp >/dev/null && exit 0

ws=$(hyprctl monitors -j | jq -c '[.[].activeWorkspace.id]')
geo=$(hyprctl clients -j \
    | jq -r --argjson ws "$ws" '.[] | select(.mapped and (.hidden | not))
        | select(.workspace.id as $w | $ws | index($w))
        | "\(.at[0]),\(.at[1]) \(.size[0])x\(.size[1])"' \
    | slurp) || exit 0

file=~/Pictures/Screenshots/$(date +%F_%H-%M-%S).png
grim -g "$geo" - | tee "$file" | wl-copy --type image/png
