#!/usr/bin/env bash
# Run both restore modes in an isolated home, without activating any services.
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
export HOME="$tmp" XDG_CONFIG_HOME="$tmp/.config" XDG_STATE_HOME="$tmp/.local/state"
export XDG_DATA_HOME="$tmp/.local/share" T3CODE_HOME="$tmp/.t3" OMARCHY_PATH="$tmp/stock"
settings="$XDG_CONFIG_HOME/zed/settings.json"
themes="$XDG_CONFIG_HOME/zed/themes"
sync="$HOME/.local/bin/omarchy-zed-foot"

./restore.sh --apply --zed-only
cmp zed/settings.json "$settings"
cmp zed/omazed-foot.json "$themes/omazed-foot.json"
test -x "$sync"
for ext in path service; do
    cmp "sync/omarchy-zed-foot.$ext" "$XDG_CONFIG_HOME/systemd/user/omarchy-zed-foot.$ext"
done
"$sync"
cmp zed/omazed-foot.json "$themes/omazed-foot.json"
test ! -e "$XDG_CONFIG_HOME/foot"
test ! -e "$T3CODE_HOME"
test ! -e "$XDG_DATA_HOME/amber-haze"

for original in '{"theme":"Other"}' '{"theme":{"mode":"system"}}' '// personal settings'; do
    printf '%s\n' "$original" > "$settings"
    ./restore.sh --apply --zed-only
    test "$(cat "$settings")" = "$original"
done

mkdir -p "$XDG_CONFIG_HOME/hypr" "$XDG_STATE_HOME/omarchy/current/theme"
touch "$XDG_CONFIG_HOME/hypr/hyprland.lua"
echo '{"theme":"Omazed","buffer_font_family":"Custom","tab_size":3}' > "$settings"
cp "$settings" "$tmp/original"
./restore.sh --apply
./restore.sh --apply
cmp "$tmp/original" "$XDG_STATE_HOME"/omarchy/backups/*/"${settings#/}"
jq -e '.theme=="Omazed Foot" and .buffer_font_family=="Custom" and .tab_size==3' "$settings"
test "$(grep -Fxc -- "$(head -1 desktop/blur.lua)" "$XDG_CONFIG_HOME/hypr/hyprland.lua")" = 1
cmp desktop/foot.ini "$XDG_CONFIG_HOME/foot/foot.ini"
cmp t3/omarchy.json "$T3CODE_HOME/userdata/themes/omarchy.json"
diff -qr helium/amber-haze "$XDG_DATA_HOME/amber-haze"

# Simulate Omazed and Foot publishing a new palette and blur preference.
echo '{"themes":[{"name":"Omazed","style":{"background":"#123456","text":"#abcdef"}}]}' > "$themes/omazed.json"
echo -e '[colors-dark]\nblur=yes' > "$XDG_STATE_HOME/omarchy/current/theme/foot.ini"
"$sync"
jq -e '.themes[0].style | .background=="#123456d9" and .["background.appearance"]=="blurred"
    and .text=="#abcdef" and .["editor.background"]=="#00000000"' "$themes/omazed-foot.json"
sed -i 's/^alpha=.*/alpha=1/' "$XDG_CONFIG_HOME/foot/foot.ini"
"$sync"
jq -e '.themes[0].style["background.appearance"]=="opaque"' "$themes/omazed-foot.json"
