#!/usr/bin/env bash
# Restore the files only. Desktop activation and browser opt-in are in README.md.
set -euo pipefail
umask 077
cd -- "$(dirname -- "${BASH_SOURCE[0]}")"
usage() {
    cat <<'HELP'
Amber Haze for Omarchy
Run one command per app, or restore the complete personal desktop.

  ./restore.sh --apply --foot-only     Append opacity and blur to Foot's dark colors
  ./restore.sh --apply --zed-only      Install Omazed Foot and its sync units
  ./restore.sh --apply --helium-only   Install the extension and wallpaper sync files
  ./restore.sh --apply --t3-only       Install the T3 Code theme and wallpaper sync files
  ./restore.sh --apply --laptop-only   Install battery lid sleep and lock timing by power source
  ./restore.sh --apply                 Restore all apps, the bar, Foot config and Hyprland overrides

Existing files are backed up. No services are started. See README.md for activation.
HELP
}
if (( $# == 0 )) || [[ $1 == --help || $1 == -h ]]; then
    usage
    exit 0
fi
if [[ $1 != --apply ]] || (( $# > 2 )); then
    usage >&2
    exit 2
fi
mode=${2-}
if (( $# == 2 )) && [[ -z $mode ]]; then usage >&2; exit 2; fi
case "$mode" in
    --foot-only|--helium-only|--t3-only|--laptop-only) ;;
    --zed-only|"") command -v jq >/dev/null || { echo "Install jq first." >&2; exit 1; } ;;
    *) usage >&2; exit 2 ;;
esac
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

# Match the marker comment so reruns preserve any local adjustments.
append_once() {
    local snippet=$1 dst=$2
    if [[ -f $dst ]] && grep -Fxq -- "$(head -n 1 "$snippet")" "$dst"; then return; fi
    { if [[ -f $dst ]]; then cat "$dst"; fi; printf '\n'; cat "$snippet"; } > "$work/merged"
    put "$work/merged" "$dst"
}

work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT

# Omarchy retints open Foot windows using the generated theme's last alpha.
# Carry the same value into that file on every switch. Leave custom templates alone.
restore_foot_template() {
    local stock="${OMARCHY_PATH:-/usr/share/omarchy}/default/themed/foot.ini.tpl"
    local target="$config/omarchy/themed/foot.ini.tpl"
    [[ -f $stock ]] || return 0
    if [[ -e $target || -L $target ]]; then
        echo "Kept existing Foot template. Check its alpha for live theme switches."
        return 0
    fi
    { cat "$stock"; printf '\n'; cat desktop/foot-glass.ini; } > "$work/foot.ini.tpl"
    put "$work/foot.ini.tpl" "$target"
}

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

restore_helium() {
    local file
    for file in manifest.json align.js github.css twitch.css youtube.css haze.jpg haze-light.jpg; do
        put "helium/amber-haze/$file" "$data/amber-haze/$file"
    done
}

restore_t3() {
    local current="${XDG_STATE_HOME:-$HOME/.local/state}/omarchy/current/theme"
    local stage="$work/t3" next="$work/t3/.local/state/omarchy/current/next-theme"
    local palette=t3/omarchy.json
    put t3/t3code.css.tpl "$config/omarchy/themed/t3code.css.tpl"
    # Render only the T3 template in a scratch home. Reuse the active palette
    # and Omarchy's corner handling without reapplying the desktop theme.
    if [[ -f $current/colors.toml && -f $current/t3code.json ]] &&
        command -v omarchy-theme-set-templates >/dev/null &&
        command -v omarchy-theme-set-t3code >/dev/null; then
        mkdir -p "$next" "$stage/.config/omarchy/themed" "$stage/.t3/userdata"
        cp t3/t3code.css.tpl "$stage/.config/omarchy/themed/"
        cp "$current"/{colors.toml,t3code.json} "$next/"
        if [[ -f $current/light.mode ]]; then touch "$next/light.mode"; fi
        HOME="$stage" OMARCHY_PATH="$stage" omarchy-theme-set-templates
        mv "$next" "${next%/*}/theme"
        HOME="$stage" T3CODE_HOME="$stage/.t3" omarchy-theme-set-t3code
        palette="$stage/.t3/userdata/themes/omarchy.json"
        [[ -s $palette ]] || { echo "Could not render the active T3 theme." >&2; exit 1; }
    fi
    put "$palette" "$themes/omarchy.json"
    put t3/omarchy.webp "$themes/omarchy.webp"
}

restore_wallpaper_sync() {
    local unit
    put sync/omarchy-t3-wallpaper "$HOME/.local/bin/omarchy-t3-wallpaper" 700
    for unit in service path; do
        put "sync/omarchy-t3-wallpaper.$unit" "$config/systemd/user/omarchy-t3-wallpaper.$unit"
    done
}

restore_laptop() {
    local name
    for name in lid-battery-sleep lock-timeout-by-power; do
        put "laptop/$name" "$HOME/.local/bin/$name" 700
        put "laptop/$name.service" "$config/systemd/user/$name.service"
    done
}

if [[ -n $mode ]]; then
    case "$mode" in
        --foot-only) append_once desktop/foot-glass.ini "$config/foot/foot.ini"; restore_foot_template ;;
        --zed-only) restore_zed ;;
        --helium-only) restore_helium; restore_wallpaper_sync ;;
        --t3-only) restore_t3; restore_wallpaper_sync ;;
        --laptop-only) restore_laptop ;;
    esac
    echo "Files restored. Follow the app's activation steps in README.md."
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
restore_foot_template
append_once desktop/looknfeel.lua "$config/hypr/looknfeel.lua"
append_once desktop/blur.lua "$config/hypr/hyprland.lua"
for file in colors.toml backgrounds/0-ship-at-sea.jpg; do
    # Only pin an override when the stock files differ or an overlay exists.
    overlay="$config/omarchy/themes/matte-black/$file"
    if [[ -e $overlay ]] || ! cmp -s "desktop/matte-black/$file" "${OMARCHY_PATH:-/usr/share/omarchy}/themes/matte-black/$file"; then
        put "desktop/matte-black/$file" "$overlay"
    fi
done
restore_t3
restore_helium
restore_wallpaper_sync
restore_zed
echo "Files restored. Follow the activation steps in README.md."
