#!/usr/bin/env bash
# Opens the startup layout once at sway login:
#   ws1: empty kitty + kitty running btop
#   ws2: Firefox (new tab)
#   ws5: Firefox (new tab)
#   ws7: Firefox with WhatsApp Web
#
# Each program is launched, the script waits for its window to show up,
# then moves that exact window (by con_id) to the target workspace.
# Workspace names are read from the "set $wsN ..." lines in the sway config.

CONFIG="$HOME/.config/sway/config"

# Full name of workspace N as defined by `set $wsN "..."` in the config.
ws_name() {
    sed -n "s/^set \$ws$1 \"\(.*\)\"[[:space:]]*$/\1/p" "$CONFIG" | head -n1
}

# IDs of all current windows with the given app_id.
window_ids() {
    swaymsg -t get_tree | jq -r --arg app "$1" \
        '.. | objects | select(.type == "con" or .type == "floating_con")
             | select(.app_id == $app) | .id'
}

# launch_on <workspace number> <app_id> <command...>
launch_on() {
    local num="$1" app="$2"; shift 2
    local name before id
    name="$(ws_name "$num")"
    [ -n "$name" ] || name="$num"
    before="$(window_ids "$app")"

    "$@" >/dev/null 2>&1 &
    disown

    # Wait up to 30 s for a new window of that app to appear.
    for _ in $(seq 1 150); do
        sleep 0.2
        id="$(comm -13 <(sort <<<"$before") <(window_ids "$app" | sort) | head -n1)"
        if [ -n "$id" ]; then
            swaymsg "[con_id=$id] move container to workspace number \"$name\"" >/dev/null
            return 0
        fi
    done
    echo "startup-layout: no new $app window for: $*" >&2
    return 1
}

launch_on 1 kitty   kitty
launch_on 1 kitty   kitty btop
launch_on 2 firefox firefox --new-window about:newtab
launch_on 5 firefox firefox --new-window about:newtab
launch_on 7 firefox firefox --new-window https://web.whatsapp.com

# Show workspace 5 on the left monitor and workspace 1 on the main one.
swaymsg "workspace number \"$(ws_name 5)\"" >/dev/null
swaymsg "workspace number \"$(ws_name 1)\"" >/dev/null
