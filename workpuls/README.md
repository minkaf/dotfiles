# Workpuls (Wayland)

A patch for the Workpuls (Insightful) Linux agent so its tracking works on Hyprland. It covers both native Wayland and XWayland windows.

The stock agent tracks through X11 only. On Hyprland that means:
- the active app and window title are "Unknown" for Wayland windows;
- browser URLs are missing;
- idle time is garbage;
- the screenshot call segfaults.

This patch makes it report real data from Hyprland instead. It only changes how the data is read; nothing is faked, and the upload and server code is untouched.

## Files

| File | What |
|---|---|
| `workpuls-wayland.patch` | Diff against the unpacked `app.asar`. Apply with `patch -p1`. |
| `wl-idle-watch.c` | Small Wayland client that reports real input idle time (`ext-idle-notify-v1`). Built by `build.sh`. |
| `build.sh` | Stock AppImage → `Workpuls-Wayland.AppImage`. |

What the patch changes:
- **`tracker/dist/os/linux/hyprland.js`** (new):
  - active window from Hyprland's IPC socket (`j/activewindow`);
  - Chromium/Chrome/Brave/Vivaldi/Opera/Edge URLs, by matching the window title in the browser's History database (same approach as the native addon);
  - idle time from `wl-idle-watch`.
- **`tracker/dist/os/linux/index.js`**: switches to `hyprland.js` only when `HYPRLAND_INSTANCE_SIGNATURE` is set. On X11 the original code runs unchanged. Screenshots return an error instead of segfaulting.
- **`dist/lib/linux-desktop-integration.js`**: stops the app writing `~/.local/share/applications/workpuls-agent.desktop` on every start. Shelly already makes a menu entry; without this you get a duplicate, and the patched build would repoint the stock entry at itself.

## Build

```sh
./build.sh                                  # ~/.local/bin/Workpuls.AppImage -> ./Workpuls-Wayland.AppImage
./build.sh /path/to/Workpuls.AppImage out.AppImage
shelly install appimage ./Workpuls-Wayland.AppImage
```

Needs: `npx`, `gcc`, `wayland-scanner`, `wayland-protocols`, `patch`, and `appimagetool`. It looks for `appimagetool` in PATH, `~/.local/bin` and `~/Downloads`, or you can set `APPIMAGETOOL=...`. The input AppImage is never modified.

Quit the stock Workpuls before starting the Wayland one. They share `~/.config/workpuls-agent` (same login) and a single-instance lock.

## Monitoring: `wpstat`

`wpstat` checks that the agent is really tracking and uploading. It's a Python script with no dependencies. It reads the agent's own SQLite store (`~/.config/workpuls-agent/storage`, opened read-only), its daily logs and `/proc`. It never writes to the agent's files or contacts the server, and it works with the stock build too.

```sh
ln -s ~/dotfiles/workpuls/wpstat ~/.local/bin/wpstat
wpstat               # health report; exit 0 ok / 1 warn / 2 fail
wpstat today         # tracked/active/idle time, top apps and domains, hourly timeline
wpstat today 2026-12-08
wpstat watch         # live view
wpstat --waybar      # JSON for the custom/workpuls module in ../waybar
```

What it checks:
- the agent process and `wl-idle-watch` are alive;
- the log is still being written;
- the current fragment matches `hyprctl activewindow`;
- browser fragments have URLs;
- the upload queue (`processed = 0` rows) and the last `POST /pipeline … 200`;
- failed server calls and agent errors in the last hour;
- a privacy line: screenshot and recording settings, stored screenshots/recordings/click data (all should be 0), and keystroke/click counts.

The local store only has raw app/title/URL data. Productive/unproductive labels are applied on Insightful's servers, so `wpstat` can't show them.

## When Workpuls updates

1. Run `build.sh` against the new AppImage.
2. If it stops with "patch does not apply", Insightful changed `index.js` or `linux-desktop-integration.js`. Re-apply the same edits by hand; they're small and easy to see in the patch.
3. Check that `@insightfulio/tracker/build/Release/tracker.node` still links only X11 (`readelf -d`). If upstream ever adds Wayland support, this patch is no longer needed.

## Notes

- The patched build has only been tested offline: the tracker module was compared against `hyprctl activewindow`, and the app was started without logging in. A real clocked-in session hasn't been tested.
- Keystroke and click counts still need the `input` group, same as stock.
- **Tray icon needs `libappindicator` (gtk3) installed** (`sudo pacman -S libappindicator`). Workpuls ships Electron 21, which has no built-in StatusNotifierItem support: it `dlopen`s `libappindicator3.so` and, if that fails, falls back to an XEmbed `GtkStatusIcon`, which waybar can't show. The `libappindicator.so.1` bundled in the AppImage is the GTK2 build, so Electron can't use it. `libayatana-appindicator` alone isn't enough, because Electron 21 doesn't look for that name. This also affects the stock build.
- This is a modified build of employer-installed monitoring software. Check with HR/IT before using it for work.
