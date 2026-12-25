#!/usr/bin/env bash
# Check the scope of each installer without touching a real home or starting services.
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
select_home() {
    export HOME="$tmp/$1"
    export XDG_CONFIG_HOME="$HOME/.config" XDG_DATA_HOME="$HOME/.local/share"
    export XDG_STATE_HOME="$HOME/.local/state" T3CODE_HOME="$HOME/.t3"
}

select_home preview
./restore.sh >/dev/null
for arg in --typo "" all; do
    if ./restore.sh --apply "$arg" 2>/dev/null; then exit 1; fi
done
test ! -e "$HOME"

select_home foot
mkdir -p "$XDG_CONFIG_HOME/foot"
ini="$XDG_CONFIG_HOME/foot/foot.ini"
printf '[main]\nfont=monospace:size=11\n[colors-dark]\nalpha=0.95\n' > "$ini"
cp "$ini" "$tmp/original"
./restore.sh --apply --foot-only
cp "$ini" "$tmp/first"
mkdir -p "$XDG_CONFIG_HOME/omarchy/themed"
echo custom > "$XDG_CONFIG_HOME/omarchy/themed/foot.ini.tpl"
./restore.sh --apply --foot-only
cmp "$ini" "$tmp/first"
grep -qx custom "$XDG_CONFIG_HOME/omarchy/themed/foot.ini.tpl"
cmp "$XDG_STATE_HOME"/omarchy/backups/*/"${ini#/}" "$tmp/original"
grep -q '^font=monospace:size=11$' "$ini"
grep -q '^alpha=0.85$' "$ini"
test ! -e "$XDG_CONFIG_HOME/systemd"
if command -v foot >/dev/null; then foot --check-config -c "$ini"; fi

for app in helium t3; do
    select_home "$app"
    ./restore.sh --apply "--$app-only"
    test ! -e "$XDG_CONFIG_HOME/zed"
    test ! -e "$XDG_CONFIG_HOME/foot"
    test ! -e "$XDG_CONFIG_HOME/hypr"
    test ! -e "$XDG_CONFIG_HOME/net.imput.helium"
    test -x "$HOME/.local/bin/omarchy-t3-wallpaper"
    for ext in path service; do
        cmp "sync/omarchy-t3-wallpaper.$ext" "$XDG_CONFIG_HOME/systemd/user/omarchy-t3-wallpaper.$ext"
    done
    if [[ $app == helium ]]; then
        diff -qr helium/amber-haze "$XDG_DATA_HOME/amber-haze"
        test ! -e "$T3CODE_HOME"
        test ! -e "$XDG_CONFIG_HOME/omarchy"
    else
        cmp t3/omarchy.json "$T3CODE_HOME/userdata/themes/omarchy.json"
        cmp t3/omarchy.webp "$T3CODE_HOME/userdata/themes/omarchy.webp"
        cmp t3/t3code.css.tpl "$XDG_CONFIG_HOME/omarchy/themed/t3code.css.tpl"
        test ! -e "$XDG_DATA_HOME/amber-haze"
    fi
done

select_home laptop
./restore.sh --apply --laptop-only
for name in lid-battery-sleep lock-timeout-by-power; do
    cmp "laptop/$name" "$HOME/.local/bin/$name"
    test -x "$HOME/.local/bin/$name"
    cmp "laptop/$name.service" "$XDG_CONFIG_HOME/systemd/user/$name.service"
done
test ! -e "$XDG_CONFIG_HOME/omarchy"
