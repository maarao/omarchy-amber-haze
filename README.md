# Amber Haze

Amber Haze follows your [Omarchy](https://github.com/omacom/omarchy) palette and wallpaper across light and dark themes. Foot and Zed show the desktop through an 85% opaque background. T3 Code and Helium use blurred copies of the same wallpaper so text, controls and video stay sharp. The screenshots show my Matte Black setup.

![Zed and Foot on either side of a ship at sunset, with the waves visible through both windows](docs/desktop.webp)

[Install one app](#install-one-app) · [Wallpaper sync](#wallpaper-sync) · [Full desktop restore](docs/desktop.md) · [Undo changes](docs/desktop.md#undo-changes)

## Install one app

These are my personal dotfiles, shared as-is. I use Omarchy 4.6 with Lua-based Hyprland, Wayland and systemd user services. You can try any one app without changing your bar, keybindings or window layout.

```bash
git clone https://github.com/maarao/omarchy-amber-haze.git
cd omarchy-amber-haze
./restore.sh --help
```

Run the command for the app you want as your normal user. The [installer](restore.sh) backs up files it replaces and prints the backup path. It leaves service activation to you.

| App | Install | What changes |
| --- | --- | --- |
| [Foot](#foot) | `./restore.sh --apply --foot-only` | Adds opacity and blur to your dark colors |
| [Zed](#zed) | `./restore.sh --apply --zed-only` | Installs Omazed Foot and its theme watcher |
| [Helium](#helium) | `./restore.sh --apply --helium-only` | Installs the unpacked extension and wallpaper sync files |
| [T3 Code](#t3-code) | `./restore.sh --apply --t3-only` | Installs the Omarchy theme, CSS template and wallpaper sync files |
| [Laptop power](#laptop-power) | `./restore.sh --apply --laptop-only` | Sleeps a docked laptop on battery and sets lock timing by power source |

> [!IMPORTANT]
> Running `./restore.sh --apply` **without an app flag** restores my [whole desktop](docs/desktop.md). That replaces your Foot configuration and bar layout and adds Hyprland overrides.

### Foot

Open a new terminal. The [four-line snippet](desktop/foot-glass.ini) adds `alpha=0.85` and `blur=yes` to the end of `~/.config/foot/foot.ini`. For terminals already open during a theme switch, Omarchy reads alpha from the generated theme. The installer copies Omarchy’s Foot template to `~/.config/omarchy/themed/foot.ini.tpl` and adds the same snippet there. It preserves an existing user template. If you customize the opacity, keep the final alpha in both files in sync. Blur requires compositor support. The full desktop uses two blur passes at size 5.

### Zed

The Zed installer requires jq. Select **Omazed Foot** in the theme picker. The bundled theme works on its own. The installer preserves an existing font and leaves commented settings, symlinks, theme schedules and other selected themes alone.

For live updates, install [Omazed](https://github.com/aps6/omazed), Python 3 and jq. If this is your first time using Omazed, run `omazed setup` before installing the Zed files. Then enable the watcher.

```bash
systemctl --user daemon-reload
systemctl --user enable --now omarchy-zed-foot.path omarchy-zed-foot.service
```

The [generator](sync/omarchy-zed-foot) combines Omazed’s palette with Foot’s startup color section and its standard Omarchy include. It writes a separate `omazed-foot.json`, so the original **Omazed** theme stays available. If Foot has no alpha setting, live sync defaults to opaque.

### Helium

1. Open `chrome://extensions` in Helium and enable **Developer mode**.
2. Choose **Load unpacked** and select `~/.local/share/amber-haze`. Press Ctrl+H in the file chooser to reveal hidden directories if needed.
3. Refresh GitHub, YouTube or Twitch. For a matching new tab, upload `haze.jpg` from that directory as the local background and hide shortcuts.

After upgrading an unpacked copy, click **Reload** on its extension card and refresh your tabs.

The [extension](helium/amber-haze/manifest.json) runs on `github.com`, `www.youtube.com` and `www.twitch.tv`. Each site selects a light or dark version of the wallpaper to match its own appearance, even when the desktop uses the opposite mode. It uses one fixed image per page, including the margins around YouTube videos and the area behind Twitch chat. It supports 7TV if you already use it. Fullscreen video keeps the native player background.

> [!NOTE]
> The extension makes both blurred images available to those three sites. It does no network fetching of its own. If you want a fixed background while T3 Code syncs, skip the Helium installer and load `helium/amber-haze/` directly from this clone. The watcher writes only to the installed copy.

Wayland hides absolute window positions. The [crop calculation](helium/amber-haze/align.js) is tuned for a single tiled window with 6 px outer gaps, a 2 px border and 1× or 2× display scaling. Split windows, floating windows and fractional scaling can shift the crop.

### T3 Code

Start T3 Code once before installing. Select **Omarchy** in its theme picker. The installer uses Omarchy’s current T3 palette when available and falls back to the bundled snapshot. The [CSS template](t3/t3code.css.tpl) follows future theme changes. T3 Code uses an 85% palette tint and softens highlights in dark mode or shadows in light mode. Neither T3 Code nor Helium needs Foot.

### Laptop power

The full desktop restore leaves these two out, so install them separately.

- [`lid-battery-sleep`](laptop/lid-battery-sleep) suspends a laptop that has its lid closed and an external monitor attached once it runs on battery. Without it, a docked laptop stays awake. It does nothing while another service holds the lid switch.
- [`lock-timeout-by-power`](laptop/lock-timeout-by-power) locks after 2 idle hours with no screensaver on AC. On battery the screensaver starts after 2.5 minutes and the lock after 5. Change the values at the top of the script.

```bash
systemctl --user daemon-reload
systemctl --user enable --now lid-battery-sleep.service lock-timeout-by-power.service
```

To check on lid close as well as on unplug, add this to `~/.config/hypr/bindings.lua`. The switch name is for Apple laptops. Find yours with `hyprctl devices`.

```lua
o.bind("switch:on:Apple SMC power/lid events", nil, "lid-battery-sleep check", { locked = true })
```

## Wallpaper sync

![Three wallpaper changes shown beside the same GitHub page in Helium, shifting from amber waves to a pink lake and a misty forest](docs/wallpaper-sync.webp)

*The original wallpaper on the left and the same GitHub page in Helium on the right, captured after each refresh.*

Foot and Zed show the real desktop through their windows. For Helium and T3 Code, one optional [local renderer](sync/omarchy-t3-wallpaper) watches Omarchy’s current background and palette. It needs ImageMagick 7 and jq. Install FFmpeg for video wallpapers, which use the first frame.

```bash
systemctl --user daemon-reload
systemctl --user enable --now omarchy-t3-wallpaper.path omarchy-t3-wallpaper.service
```

The watcher updates whichever integrations are installed. Helium uses a 72% tint under the sites’ own backgrounds and adjusts the tint for contrast when a page and the desktop use different modes. It also replaces Helium’s **Default profile** new-tab image if the extension is installed and a local background is enabled. Save a copy of any existing custom image first. Open a new tab or refresh an existing page after changing wallpapers.

See [troubleshooting and rollback](docs/desktop.md#check-sync) for service logs, backups and removal.

## Testing

Run `tests/restore-apps.sh`, `tests/restore-zed.sh` and `tests/wallpaper.sh` for isolated install and wallpaper checks. On Omarchy with Foot and Omazed installed, `tests/palettes.sh` exercises the installed palettes in a temporary home. It leaves the live desktop theme alone.

## Credits and license

My additions are [MIT licensed](LICENSE). The Matte Black palette, desktop configuration and T3 styling are based on [Omarchy](https://github.com/omacom/omarchy). The ship, lake and forest images come from [Omarchy theme backgrounds](https://github.com/omacom/omarchy-themes-backgrounds). Both projects use the [Omarchy MIT notice](notices/omarchy.txt). The Zed theme derives from [Omazed](https://github.com/aps6/omazed) under its [MIT notice](notices/omazed.txt).
