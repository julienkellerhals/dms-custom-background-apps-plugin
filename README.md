# Background Apps for DankMaterialShell

Show configured background AppImage-style processes in the DankBar and terminate them from a popout.

The plugin ships with Tidewave and Livebook defaults, and the tracked app list is editable in DMS settings.

## Install

Copy this repository directory to the DMS plugin directory:

```sh
mkdir -p ~/.config/DankMaterialShell/plugins
cp -a . ~/.config/DankMaterialShell/plugins/backgroundApps
```

Then enable **Background Apps** in DMS Settings -> Plugins and add the `backgroundApps` widget to your DankBar.

## Configure Apps

Open the plugin settings and edit **Tracked apps**.

Each app supports:

- `id`: stable identifier without spaces.
- `name`: label shown in the popout.
- `iconName`: icon theme name.
- `fallbackIcon`: Material icon name used when `iconName` is unavailable.
- `processNames`: comma-separated exact process names checked with `pgrep -x`.
- `appImagePath`: absolute AppImage path. This is converted into a `pgrep -f` regex.
- `matchPatterns`: semicolon-separated extra `pgrep -f` regex patterns.

The widget is hidden when none of the configured apps are running.

## Defaults

```json
[
  {
    "id": "tidewave",
    "name": "Tidewave",
    "iconName": "tidewave",
    "fallbackIcon": "waves",
    "processNames": "tidewave-app",
    "appImagePath": "$HOME/.local/opt/tidewave/tidewave.AppImage"
  },
  {
    "id": "livebook",
    "name": "Livebook",
    "iconName": "livebook",
    "fallbackIcon": "menu_book",
    "processNames": "livebook",
    "appImagePath": "$HOME/.local/opt/livebook/livebook.AppImage"
  }
]
```

## Notes

This is a normal DMS widget plugin. Current DMS does not expose a plugin API for injecting entries into the built-in `SystemTrayBar` model, so the plugin renders as its own DankBar widget.
