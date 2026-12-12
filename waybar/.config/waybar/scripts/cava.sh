#!/usr/bin/env bash
# Tiny cava visualizer for Waybar: prints one line of bar glyphs per frame.
# Shows flat bars during silence/pause; prints an empty line (module hides)
# only when no app has an audio stream open in PipeWire.

bars="▁▂▃▄▅▆▇█"
conf="${XDG_RUNTIME_DIR:-/tmp}/waybar-cava.conf"

cat >"$conf" <<EOF
[general]
bars = 10
framerate = 30
sleep_timer = 0

[input]
method = pipewire
source = auto

[output]
method = raw
raw_target = /dev/stdout
data_format = ascii
ascii_max_range = 7
EOF

# stop a cava left over from a previous Waybar
pkill -f "cava -p $conf" 2>/dev/null

map="s/;//g;"
for i in {0..7}; do map+="s/$i/${bars:$i:1}/g;"; done

n=0 active=0
cava -p "$conf" | sed -u "$map" | while IFS= read -r line; do
    # once a second, ask PipeWire whether any app has an audio stream open
    if (( n++ % 30 == 0 )); then
        pactl list short sink-inputs | grep -q . && active=1 || active=0
    fi
    (( active )) && printf '%s\n' "$line" || echo
done
