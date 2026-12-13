#!/usr/bin/env bash
# Run with Omarchy, Omazed, ImageMagick and jq installed. No live theme changes.
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
stock=${OMARCHY_PATH:-/usr/share/omarchy}
export HOME="$tmp" XDG_STATE_HOME="$tmp/.local/state" XDG_CONFIG_HOME="$tmp/.config"
export XDG_DATA_HOME="$tmp/.local/share" T3CODE_HOME="$tmp/.t3" XDG_RUNTIME_DIR="$tmp"
current="$XDG_STATE_HOME/omarchy/current"
styles="$XDG_DATA_HOME/amber-haze"
themes="$XDG_CONFIG_HOME/zed/themes"
t3="$T3CODE_HOME/userdata/themes"
mkdir -p "$current" "$themes" "$XDG_CONFIG_HOME/foot" "$tmp/default/themed"
cp "$stock"/default/themed/{t3code.json,foot.ini}.tpl "$tmp/default/themed/"
printf '[main]\ninclude=~/.local/state/omarchy/current/theme/foot.ini\n' > "$XDG_CONFIG_HOME/foot/foot.ini"
./restore.sh --apply --foot-only >/dev/null
magick -size 180x100 gradient:orange-navy "$current/background.png"
ln -s background.png "$current/background"
./restore.sh --apply --helium-only >/dev/null
./restore.sh --apply --zed-only >/dev/null
dark=0 light=0
for file in "$stock"/themes/*/colors.toml; do
    color=$(omarchy-theme-color --file "$file" background)
    mode=$(omarchy-theme-color --file "$file" mode)
    mkdir "$current/next-theme"
    cp "$file" "$current/next-theme/"
    if [[ -f ${file%/*}/light.mode ]]; then touch "$current/next-theme/light.mode"; fi
    OMARCHY_PATH="$tmp" omarchy-theme-set-templates
    rm -rf "$current/theme"
    mv "$current/next-theme" "$current/theme"
    grep -qx 'alpha=0.85' "$current/theme/foot.ini"
    foot --check-config -c "$XDG_CONFIG_HOME/foot/foot.ini"
    ./restore.sh --apply --t3-only >/dev/null
    jq -e --arg mode "$mode" --arg color "$color" '
        .appearance == $mode and .canvas == $color and (.css | contains("--theme-background-image"))
        and (.css | contains("{{") | not)' "$t3/omarchy.json" >/dev/null
    bash /usr/bin/omazed-generator.sh "$file" "$themes" /usr/bin/omazed-theme.tpl "$mode" opaque >/dev/null
    "$HOME/.local/bin/omarchy-zed-foot"
    jq -e --arg color "$color" '.themes[0].style |
        (.background | ascii_downcase) == ($color + "d9" | ascii_downcase)
        and .["background.appearance"] == "blurred"' "$themes/omazed-foot.json" >/dev/null
    "$HOME/.local/bin/omarchy-t3-wallpaper"
    for image in "$styles/haze.jpg" "$styles/haze-light.jpg" "$t3/omarchy.webp"; do
        [[ $(magick identify -format '%wx%h' "$image") == 180x100 ]]
    done
    # Opposite-mode sites must still have the right contrast.
    [[ $(magick "$styles/haze.jpg" -format '%[fx:mean < 0.45]' info:) == 1 ]]
    [[ $(magick "$styles/haze-light.jpg" -format '%[fx:mean > 0.60]' info:) == 1 ]]
    bright=$(magick "$t3/omarchy.webp" -format '%[fx:mean > 0.5]' info:)
    if [[ $mode == light ]]; then
        [[ $bright == 1 ]]
        ((++light))
    else
        [[ $bright == 0 ]]
        ((++dark))
    fi
    echo "Passed ${file%/*} ($mode)"
done
(( light > 0 && dark > 0 ))
echo "$light light and $dark dark palettes passed"
