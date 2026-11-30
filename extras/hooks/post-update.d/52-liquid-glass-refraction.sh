#!/bin/bash
# Liquid Glass: after `omarchy update`, rebuild the hyprglass plugin if it was
# built before and Hyprland's minor version changed. hyprglass pauses itself on
# a version mismatch, so until then the theme just shows its blur-only look.
# Never fails the hook runner.

BASE="$HOME/.local/share/liquid-glass"
BUILD="$HOME/.config/omarchy/themes/liquid-glass/extras/scripts/build-hyprglass.sh"
[[ -f $BASE/hyprglass.so && -x $BUILD ]] || exit 0

current=$(hyprctl version 2>/dev/null | sed -n 's/^Hyprland \([0-9]*\.[0-9]*\)\.[0-9]*.*/\1/p' | head -n1)
built=$(cat "$BASE/hyprglass.hyprland" 2>/dev/null)
[[ -n $current && $current != "$built" ]] || exit 0

if "$BUILD" --quiet; then
  notify-send "Liquid Glass" "Refraction plugin rebuilt for Hyprland $current. Restart Hyprland to use it." 2>/dev/null
else
  notify-send -u normal "Liquid Glass" "Could not rebuild the refraction plugin for Hyprland $current; using blur only. See $BASE/build.log" 2>/dev/null
fi
exit 0
