#!/usr/bin/env bash
# Now-playing for Waybar (MPRIS via playerctl): "▶ Artist - Title".
# Prints an empty line (module hides) when nothing is playing or paused.

sep=$'\x1f'   # unit separator: unlike tab, read won't collapse empty fields
playerctl -F metadata --format "{{status}}$sep{{artist}}$sep{{title}}" 2>/dev/null |
while IFS="$sep" read -r status artist title; do
    case $status in
        Playing) icon="" ;;
        Paused)  icon="" ;;
        *)       echo; continue ;;
    esac
    [[ -z $title ]] && { echo; continue; }
    text="${artist:+$artist - }$title"
    # Waybar renders Pango markup, so escape it
    text=${text//&/&amp;}; text=${text//</&lt;}; text=${text//>/&gt;}
    printf '%s %s\n' "$icon" "$text"
done
