# Restore the full desktop

[Back to Amber Haze](../README.md)

Use this for a setup like mine. To keep your window layout and bar, follow the [individual app instructions](../README.md#install-one-app).

## Before you start

I captured this setup on Omarchy 4.6.0rc3-1.87, with a Lua-based Hyprland configuration, the stock Matte Black theme, JetBrainsMono Nerd Font, and the standard Omarchy directories. The user units expect configuration in `~/.config` and state in `~/.local/state`.

- Install Foot, T3 Code, Zed, Omazed, Helium, Python 3, jq and ImageMagick 7. FFmpeg is optional for video wallpaper support.
- Start T3 Code and Helium once. If Omazed has never been initialized, run `omazed setup` first. This sets its initial theme and installs its font and palette hooks.
- Note your current theme, wallpaper and corner settings. The file backup covers files replaced by the installer. It cannot undo later desktop commands or browser choices.
- Review [the restore script](../restore.sh) and [desktop files](../desktop/). The full restore replaces Foot’s entire config, merges the saved bar into the shell settings and appends two Hyprland snippets. It preserves your monitor configuration, other shell preferences and keybindings.

## Install

Run the following from the cloned repository as your normal user. Save the printed backup path. Stop and check the configuration if Hyprland reports errors.

```bash
./restore.sh --apply
hyprctl reload
hyprctl configerrors
```

Apply the palette, rounded corners and ship wallpaper. My layout uses 3 px inner gaps, 6 px outer gaps, a 2 px border and 6 px rounding.

```bash
omarchy hyprland corners rounded
omarchy theme set matte-black
omarchy theme bg set "$HOME/.local/state/omarchy/current/theme/backgrounds/0-ship-at-sea.jpg"
```

Open a fresh Foot window. Select **Omarchy** in T3 Code and **Omazed Foot** in Zed. [Load the extension in Helium](../README.md#helium). If the bar still shows its previous layout, sign out and back in.

Enable the watchers you want. The second watcher makes a blurred copy of your current wallpaper accessible to GitHub, YouTube and Twitch through the extension. It can replace a custom new-tab image in Helium’s Default profile. [Read the sync details](../README.md#wallpaper-sync) before enabling it.

```bash
systemctl --user daemon-reload
systemctl --user enable --now omarchy-zed-foot.path omarchy-zed-foot.service
systemctl --user enable --now omarchy-t3-wallpaper.path omarchy-t3-wallpaper.service
```

## Check sync

The path units stay active. The services run once per change, then normally return to inactive.

```bash
systemctl --user is-active omarchy-zed-foot.path omarchy-t3-wallpaper.path
journalctl --user -u omarchy-zed-foot.service -u omarchy-t3-wallpaper.service -n 20
```

- **Zed stays opaque** — Check the final `alpha` in Foot’s active color section, confirm `~/.config/zed/themes/omazed.json` exists and select **Omazed Foot**. Run `omazed sync` to rebuild the source palette.
- **Helium shows the old wallpaper** — Check that the extension points to `~/.local/share/amber-haze`, reload it and refresh the page. The new tab needs a local background enabled.
- **T3 Code shows a solid color** — Check that the Omarchy theme is selected and `~/.t3/userdata/themes/omarchy.webp` exists. Run `systemctl --user start omarchy-t3-wallpaper.service` to render it again.

## Undo changes

First stop the watchers you enabled. The wallpaper watcher is shared by T3 Code and Helium.

```bash
systemctl --user disable --now omarchy-zed-foot.path omarchy-zed-foot.service
systemctl --user disable --now omarchy-t3-wallpaper.path omarchy-t3-wallpaper.service
```

1. Select your earlier themes in Zed and T3 Code. Remove Amber Haze from Helium’s extensions page and reset the new-tab background.
2. Restore the files you want from the backup path printed by the installer. It mirrors absolute paths beneath `~/.local/state/omarchy/backups/amber-haze-restore-*/`. For example, the backup of `$HOME/.config/foot/foot.ini` is at `$backup$HOME/.config/foot/foot.ini` when `backup` is the printed directory. Compare files before copying if you have edited them since.
3. Newly created files have no earlier copy. Remove only the files you installed. The sync scripts live in `~/.local/bin/`, their matching units in `~/.config/systemd/user/`, the extension in `~/.local/share/amber-haze/` and the generated Zed theme in `~/.config/zed/themes/omazed-foot.json`. For Foot-only installs, remove the appended Amber Haze block. Remove `~/.config/omarchy/themed/foot.ini.tpl` only if the installer created it. For T3 Code, check the `t3code.css.tpl` override in `~/.config/omarchy/themed/` as well as the theme files.
4. Run `systemctl --user daemon-reload`. If you restored Hyprland files, run `hyprctl reload` and `hyprctl configerrors`. Reapply your previous theme, wallpaper and corners if you changed them.
