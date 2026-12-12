#!/usr/bin/env bash
# Toggle focus between tiled and floating windows on the current workspace,
# like i3's `focus mode_toggle` / hy3's `hy3:togglefocuslayer`.
# Picks the most recently focused window of the other kind (lowest focusHistoryID).

active=$(hyprctl activewindow -j)
[ "$(jq -r '.address // empty' <<<"$active")" ] || exit 0

floating=$(jq -r '.floating' <<<"$active")
ws=$(jq -r '.workspace.id' <<<"$active")
want=$([ "$floating" = true ] && echo false || echo true)

target=$(hyprctl clients -j | jq -r --argjson ws "$ws" --argjson want "$want" '
  map(select(.mapped and (.hidden | not) and .workspace.id == $ws and .floating == $want))
  | sort_by(.focusHistoryID) | .[0].address // empty')

# Lua config: hyprctl dispatch takes a Lua expression
[ -n "$target" ] && hyprctl dispatch "hl.dsp.focus({ window = \"address:$target\" })"
