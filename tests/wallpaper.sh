#!/usr/bin/env bash
# Exercise the real image pipeline on a tiny synthetic wallpaper.
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
export HOME="$tmp" XDG_CONFIG_HOME="$tmp/.config" XDG_DATA_HOME="$tmp/.local/share"
export XDG_STATE_HOME="$tmp/.local/state" T3CODE_HOME="$tmp/.t3" XDG_RUNTIME_DIR="$tmp"
export PATH="$tmp/bin:$PATH"
state="$XDG_STATE_HOME/omarchy/current"
helium="$XDG_CONFIG_HOME/net.imput.helium/Default"
themes="$T3CODE_HOME/userdata/themes"
styles="$XDG_DATA_HOME/amber-haze"
mkdir -p "$tmp/bin" "$state/theme" "$helium" "$themes"
printf '%s\n' '#!/bin/sh' 'case "$5" in mode) echo "${MODE:-dark}";; *) echo "${COLOR:-#121212}";; esac' > "$tmp/bin/omarchy"
chmod +x "$tmp/bin/omarchy"
cp desktop/matte-black/colors.toml "$state/theme/"
magick -size 120x80 gradient:orange-black "$tmp/first.png"
ln -s "$tmp/first.png" "$state/background"
echo '{"ntp":{"custom_background_local_to_device":true}}' > "$helium/Preferences"
echo original > "$helium/background.jpg"
cp t3/omarchy.json "$themes/"
sync/omarchy-t3-wallpaper
test "$(cat "$helium/background.jpg")" = original
magick identify "$themes/omarchy.webp" >/dev/null

# Simulate a Helium-only install with an unrelated T3 theme.
mkdir -p "$styles"
cp helium/amber-haze/manifest.json "$styles/"
echo '{}' > "$themes/omarchy.json"
echo original > "$themes/omarchy.webp"
sync/omarchy-t3-wallpaper
test "$(cat "$themes/omarchy.webp")" = original
cmp "$helium/background.jpg" "$styles/haze.jpg"
cp "$styles/haze.jpg" "$tmp/first.jpg"

# Changing wallpaper refreshes both apps and respects a disabled new-tab image.
cp t3/omarchy.json "$themes/"
echo '{}' > "$helium/Preferences"
magick -size 120x80 gradient:blue-black "$tmp/second.png"
ln -sfn "$tmp/second.png" "$state/background"
sync/omarchy-t3-wallpaper
cmp "$helium/background.jpg" "$tmp/first.jpg"
if cmp -s "$styles/haze.jpg" "$tmp/first.jpg"; then exit 1; fi
magick identify "$themes/omarchy.webp" "$styles/haze.jpg" >/dev/null

# Recolor the same wallpaper after opting the test profile back in.
cp "$styles/haze.jpg" "$tmp/dark.jpg"
cp "$themes/omarchy.webp" "$tmp/dark.webp"
echo '{"ntp":{"custom_background_local_to_device":true}}' > "$helium/Preferences"
MODE=light COLOR='#eff1f5' sync/omarchy-t3-wallpaper
cmp "$helium/background.jpg" "$styles/haze-light.jpg"
if cmp -s "$styles/haze.jpg" "$tmp/dark.jpg"; then exit 1; fi
if cmp -s "$themes/omarchy.webp" "$tmp/dark.webp"; then exit 1; fi
[[ $(magick "$styles/haze.jpg" -format '%[fx:mean < 0.45]' info:) == 1 ]]
[[ $(magick "$styles/haze-light.jpg" -format '%[fx:mean > 0.60]' info:) == 1 ]]
