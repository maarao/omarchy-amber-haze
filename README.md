# Amber Haze

Personal backup of the Matte Black desktop on Omarchy 4.6.0rc3-1.87. The original ship wallpaper and color palette come from Omarchy. This snapshot includes the rendered backgrounds, so the saved look is available even before wallpaper sync runs.

- **Helium** uses the Amber Haze 1.2.0 extension on GitHub, YouTube and Twitch. Each page has one fixed wallpaper behind its panels, including YouTube video margins and Twitch chat with 7TV. A local script calculates the crop from image and display dimensions. Wayland hides absolute window coordinates, so split and floating windows use an approximate crop.
- **T3 Code and Foot** use an 85% background with opaque text. Foot uses compositor blur. T3 Code uses a blurred wallpaper generated locally.
- **Hyprland and the bar** use compact gaps, rounded corners and the saved top bar layout. The Lua files here contain only the overrides.
- **Wallpaper sync** watches Omarchy's current theme directory and regenerates the T3 Code image, extension wallpaper and opted-in Helium new-tab background.

## Restore the full setup

Use an existing Lua-based Omarchy installation with Foot, T3 Code, Helium, jq and ImageMagick. Start T3 Code and Helium once to initialize their profiles. Video wallpapers also require FFmpeg. Run these commands as your regular user from the repository root.

1. Run `./restore.sh --apply`. It saves changed files under `~/.local/state/omarchy/backups/amber-haze-restore-*/` using their original directory structure. It replaces Foot's config, merges the bar into the shell settings and appends missing Hyprland overrides. It also restores the T3 theme, local extension and sync files. It leaves browser preferences alone.
2. Apply the desktop settings and start the watcher.

   ```bash
   hyprctl reload
   hyprctl configerrors
   omarchy hyprland corners rounded
   omarchy theme set matte-black
   omarchy theme bg set "$HOME/.local/state/omarchy/current/theme/backgrounds/0-ship-at-sea.jpg"
   systemctl --user daemon-reload
   systemctl --user enable --now omarchy-t3-wallpaper.path omarchy-t3-wallpaper.service
   ```

3. Select **Omarchy** in T3 Code's theme picker. Open a fresh Foot window. If the bar has not picked up the new layout, sign out and back in.
4. In Helium, open `chrome://extensions`, enable **Developer mode**, choose **Load unpacked** and select `~/.local/share/amber-haze`. If already installed there, click its reload button instead. Refresh existing site tabs. The extension works with 7TV if installed separately.
5. In Helium's new-tab customization, upload `~/.local/share/amber-haze/haze.jpg` as a local background and hide shortcuts. Run `systemctl --user start omarchy-t3-wallpaper.service` to sync. The watcher targets Helium's Default profile. The saved layout used collapsed vertical tabs, a centered address bar and a grayscale browser theme.

## Restore just the extension

Copy the contents of `helium/amber-haze/` into `~/.local/share/amber-haze/` and follow step 4. The bundled image works without the watcher. The extension has no external dependencies and needs access only to the three sites in its manifest.

## Check sync

After a wallpaper change, check `systemctl --user is-active omarchy-t3-wallpaper.path` and `journalctl --user -u omarchy-t3-wallpaper.service -n 15`. The service runs once per change and normally returns to inactive. Refresh older tabs to pick up the new image.

This is a snapshot. Desktop wallpaper sync runs locally. Future configuration changes need a new Git commit and push. Browser profiles, saved links, chat history, credentials and screenshots are excluded.
