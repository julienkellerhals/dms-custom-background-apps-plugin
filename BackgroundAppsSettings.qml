import QtQuick
import Quickshell
import qs.Common
import qs.Modules.Plugins
import qs.Widgets

PluginSettings {
    id: root
    pluginId: "backgroundApps"

    readonly property string homeDir: Quickshell.env("HOME") || ""
    readonly property var defaultApps: [
        {
            "id": "tidewave",
            "name": "Tidewave",
            "iconName": "tidewave",
            "fallbackIcon": "waves",
            "processNames": "tidewave-app",
            "appImagePath": "$HOME/.local/opt/tidewave/tidewave.AppImage",
            "matchPatterns": ""
        },
        {
            "id": "livebook",
            "name": "Livebook",
            "iconName": "livebook",
            "fallbackIcon": "menu_book",
            "processNames": "livebook",
            "appImagePath": "$HOME/.local/opt/livebook/livebook.AppImage",
            "matchPatterns": ""
        }
    ]

    StyledText {
        width: parent.width
        text: "Background Apps"
        font.pixelSize: Theme.fontSizeLarge
        font.weight: Font.Bold
        color: Theme.surfaceText
    }

    StyledText {
        width: parent.width
        text: "Show configured AppImage-style background processes in DankBar. Add future apps by exact process name, AppImage path, or extra pgrep -f patterns."
        font.pixelSize: Theme.fontSizeSmall
        color: Theme.surfaceVariantText
        wrapMode: Text.WordWrap
    }

    StringSetting {
        settingKey: "pollSeconds"
        label: "Poll interval"
        description: "Seconds between process checks. Values below 1 second are clamped."
        placeholder: "3"
        defaultValue: "3"
    }

    ListSettingWithInput {
        settingKey: "apps"
        label: "Tracked apps"
        description: "Use a stable id without spaces. processNames is comma-separated exact process names. matchPatterns is semicolon-separated pgrep -f regex patterns."
        defaultValue: root.defaultApps
        fields: [
            {
                "id": "id",
                "label": "ID",
                "placeholder": "myapp",
                "required": true,
                "width": 90
            },
            {
                "id": "name",
                "label": "Name",
                "placeholder": "My App",
                "required": true,
                "width": 120
            },
            {
                "id": "iconName",
                "label": "Icon",
                "placeholder": "myapp",
                "width": 100
            },
            {
                "id": "fallbackIcon",
                "label": "Fallback",
                "placeholder": "apps",
                "default": "apps",
                "width": 100
            },
            {
                "id": "processNames",
                "label": "Process names",
                "placeholder": "myapp,myapp-bin",
                "width": 180
            },
            {
                "id": "appImagePath",
                "label": "AppImage path",
                "placeholder": "$HOME/.local/opt/myapp/myapp.AppImage",
                "width": 260
            },
            {
                "id": "matchPatterns",
                "label": "Extra patterns",
                "placeholder": "/[m]yapp\\.AppImage($| )",
                "width": 260
            }
        ]
    }
}
