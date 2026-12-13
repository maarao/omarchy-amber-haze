#!/usr/bin/env bash
# Restore the files only. Desktop activation and browser opt-in are in README.md.
set -euo pipefail
umask 077
cd -- "$(dirname -- "${BASH_SOURCE[0]}")"
case "$#" in
    0) echo "Read README.md, then run ./restore.sh --apply [--zed-only]."; exit 0 ;;
    1) [[ $1 == --apply ]] || { echo "Expected --apply" >&2; exit 2; } ;;
    2) [[ $1 == --apply && $2 == --zed-only ]] || { echo "Expected --apply --zed-only" >&2; exit 2; } ;;
    *) echo "Usage: ./restore.sh --apply [--zed-only]" >&2; exit 2 ;;
esac
command -v jq >/dev/null
config=${XDG_CONFIG_HOME:-"$HOME/.config"}
data=${XDG_DATA_HOME:-"$HOME/.local/share"}
themes=${T3CODE_HOME:-"$HOME/.t3"}/userdata/themes
backup_root="$HOME/.local/state/omarchy/backups"
mkdir -p "$backup_root"
backup=$(mktemp -d "$backup_root/amber-haze-restore-XXXXXXXX")
echo "Saving previous files under $backup"

put() {
    local src=$1 dst=$2 mode=${3:-600}
    if cmp -s "$src" "$dst" && [[ ! -L $dst ]]; then
        if [[ $mode != 700 || -x $dst ]]; then return; fi
    fi
    if [[ -e $dst || -L $dst ]]; then
        mkdir -p "$backup$(dirname "$dst")"
        cp -a -- "$dst" "$backup$dst"
    fi
    install -D -m "$mode" -- "$src" "$dst"
}

# Append just the two overrides, keeping the rest of the local config.
append_once() {
    local snippet=$1 dst=$2
    if [[ -f $dst ]] && grep -Fxq -- "$(head -n 1 "$snippet")" "$dst"; then return; fi
    { if [[ -f $dst ]]; then cat "$dst"; fi; printf '\n'; cat "$snippet"; } > "$work/merged"
    put "$work/merged" "$dst"
}

work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT

restore_zed() {
    local unit settings="$config/zed/settings.json"
    put zed/omazed-foot.json "$config/zed/themes/omazed-foot.json"
    put sync/omarchy-zed-foot "$HOME/.local/bin/omarchy-zed-foot" 700
    for unit in service path; do
        put "sync/omarchy-zed-foot.$unit" "$config/systemd/user/omarchy-zed-foot.$unit"
    done

    # Preserve JSONC comments, custom theme schedules and unrelated settings.
    if [[ ! -e $settings && ! -L $settings ]]; then
        put zed/settings.json "$settings"
    elif [[ -f $settings && ! -L $settings ]] && jq -e -s --slurpfile saved zed/settings.json '
        select(length == 1) | .[0] | select(type == "object")
        | select(.theme == null or .theme == "Omazed" or .theme == $saved[0].theme)
        | .theme = $saved[0].theme
        | if has("buffer_font_family") then . else .buffer_font_family = $saved[0].buffer_font_family end
    ' "$settings" > "$work/zed.json" 2>/dev/null; then
        put "$work/zed.json" "$settings"
    else
        echo "Kept existing Zed settings. Select Omazed Foot in the theme picker."
    fi
}

if [[ ${2:-} == --zed-only ]]; then
    restore_zed
    echo "Zed files restored. Follow the Zed activation steps in README.md."
    exit 0
fi

shell="$config/omarchy/shell.json"
if [[ -f $shell ]]; then
    jq -e --slurpfile bar desktop/bar.json '.bar = $bar[0]' "$shell" > "$work/shell.json"
else
    jq '{version: 1, bar: .}' desktop/bar.json > "$work/shell.json"
fi
if [[ ! -f "$config/hypr/hyprland.lua" ]]; then
    echo "Expected a Lua-based Omarchy installation with hyprland.lua." >&2
    exit 1
fi

put "$work/shell.json" "$shell"
put desktop/foot.ini "$config/foot/foot.ini"
append_once desktop/looknfeel.lua "$config/hypr/looknfeel.lua"
append_once desktop/blur.lua "$config/hypr/hyprland.lua"
for file in colors.toml backgrounds/0-ship-at-sea.jpg; do
    # Only pin an override when the stock files differ or an overlay exists.
    overlay="$config/omarchy/themes/matte-black/$file"
    if [[ -e $overlay ]] || ! cmp -s "desktop/matte-black/$file" "${OMARCHY_PATH:-/usr/share/omarchy}/themes/matte-black/$file"; then
        put "desktop/matte-black/$file" "$overlay"
    fi
done
put t3/t3code.css.tpl "$config/omarchy/themed/t3code.css.tpl"
for file in omarchy.json omarchy.webp; do put "t3/$file" "$themes/$file"; done
for file in manifest.json align.js github.css twitch.css youtube.css haze.jpg; do
    put "helium/amber-haze/$file" "$data/amber-haze/$file"
done
put sync/omarchy-t3-wallpaper "$HOME/.local/bin/omarchy-t3-wallpaper" 700
for unit in service path; do
    put "sync/omarchy-t3-wallpaper.$unit" "$config/systemd/user/omarchy-t3-wallpaper.$unit"
done
restore_zed
echo "Files restored. Follow the activation steps in README.md."
