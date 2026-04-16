import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import qs.Common
import qs.Modules.Plugins
import qs.Widgets

PluginComponent {
    id: root

    layerNamespacePlugin: "background-apps"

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

    readonly property var configuredApps: normalizeAppList(pluginData.apps || defaultApps)
    readonly property int pollIntervalMs: pollSecondsValue() * 1000

    property var pidsById: ({})
    readonly property var runningApps: configuredApps.map(app => {
            const pids = pidsById[app.id] || [];
            return Object.assign({}, app, {
                "pids": pids
            });
        }).filter(app => app.pids.length > 0)

    Component.onCompleted: {
        setVisibilityOverride(false);
        Qt.callLater(runProbe);
    }

    onConfiguredAppsChanged: Qt.callLater(runProbe)
    onRunningAppsChanged: setVisibilityOverride(runningApps.length > 0)
    onPollIntervalMsChanged: pollTimer.restart()

    Timer {
        id: pollTimer
        interval: root.pollIntervalMs
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.runProbe()
    }

    Process {
        id: probeProcess
        running: false
        command: ["sh", "-c", root.buildProbeCommand()]

        stdout: StdioCollector {
            onStreamFinished: root.updatePids(text || "")
        }
    }

    function runProbe() {
        if (!probeProcess.running)
            probeProcess.running = true;
    }

    function normalizeId(value) {
        return String(value || "").trim().replace(/[^A-Za-z0-9_.-]/g, "_");
    }

    function normalizeAppList(apps) {
        if (!Array.isArray(apps))
            return defaultApps.map(normalizeApp).filter(app => app.id !== "");
        return apps.map(normalizeApp).filter(app => app.id !== "");
    }

    function normalizeApp(app) {
        const id = normalizeId(app?.id || app?.name || "");
        return {
            "id": id,
            "name": String(app?.name || id),
            "iconName": String(app?.iconName || app?.icon || id),
            "fallbackIcon": String(app?.fallbackIcon || "apps"),
            "processNames": String(app?.processNames || ""),
            "appImagePath": String(app?.appImagePath || ""),
            "matchPatterns": String(app?.matchPatterns || "")
        };
    }

    function splitList(value, separators) {
        const raw = String(value || "").trim();
        if (!raw)
            return [];
        return raw.split(separators).map(item => item.trim()).filter(item => item !== "");
    }

    function shellQuote(value) {
        return "'" + String(value || "").replace(/'/g, "'\"'\"'") + "'";
    }

    function pollSecondsValue() {
        const value = Number(pluginData.pollSeconds || 3);
        if (!isFinite(value))
            return 3;
        return Math.max(1, value);
    }

    function regexEscape(value) {
        return String(value || "").replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
    }

    function expandPath(value) {
        const raw = String(value || "").trim();
        if (raw.indexOf("$HOME/") === 0)
            return homeDir + raw.substring(5);
        if (raw.indexOf("${HOME}/") === 0)
            return homeDir + raw.substring(7);
        if (raw.indexOf("~/") === 0)
            return homeDir + raw.substring(1);
        return raw;
    }

    function appPatterns(app) {
        let patterns = splitList(app.matchPatterns, /[;\n]+/);
        if (app.appImagePath.trim() !== "") {
            patterns = patterns.concat([regexEscape(expandPath(app.appImagePath)) + "($| )"]);
        }
        return patterns;
    }

    function buildProbeCommand() {
        let lines = ['user="${USER:-$(id -un)}"'];
        lines.push("{");
        for (let i = 0; i < configuredApps.length; i++) {
            const app = configuredApps[i];
            const processNames = splitList(app.processNames, /[,\n]+/);
            const patterns = appPatterns(app);

            for (let j = 0; j < processNames.length; j++) {
                lines.push("pgrep -u \"$user\" -x " + shellQuote(processNames[j]) + " 2>/dev/null | sed 's/^/" + app.id + " /'");
            }
            for (let k = 0; k < patterns.length; k++) {
                lines.push("pgrep -u \"$user\" -f " + shellQuote(patterns[k]) + " 2>/dev/null | sed 's/^/" + app.id + " /'");
            }
        }
        lines.push("} | sort -k1,1 -k2,2n -u");
        return lines.join("\n");
    }

    function updatePids(raw) {
        const next = {};
        const ids = configuredApps.map(app => app.id);
        const lines = raw ? raw.trim().split(/\n+/) : [];
        for (let i = 0; i < lines.length; i++) {
            const parts = lines[i].trim().split(/\s+/);
            if (parts.length < 2)
                continue;

            const id = parts[0];
            const pid = Number(parts[1]);
            if (ids.indexOf(id) === -1 || pid <= 0)
                continue;

            if (!next[id])
                next[id] = [];
            if (next[id].indexOf(pid) === -1)
                next[id].push(pid);
        }
        pidsById = next;
    }

    function iconSourceFor(app) {
        if (!app)
            return "";
        return Paths.resolveIconPath(app.iconName) || "";
    }

    function clearPids(id) {
        const next = Object.assign({}, pidsById);
        delete next[id];
        pidsById = next;
    }

    function terminateApp(app, force) {
        if (!app || !app.pids || app.pids.length === 0)
            return;

        const args = force ? ["kill", "-9"] : ["kill"];
        for (let i = 0; i < app.pids.length; i++) {
            const pid = Number(app.pids[i]);
            if (pid > 0)
                args.push(pid.toString());
        }

        if (args.length <= (force ? 2 : 1))
            return;

        Quickshell.execDetached(args);
        clearPids(app.id);
        pollTimer.restart();
    }

    Component {
        id: appIconComponent

        Item {
            id: iconRoot
            property var app: ({})

            width: root.iconSizeLarge + 8
            height: root.iconSizeLarge + 8

            IconImage {
                id: iconImage
                anchors.centerIn: parent
                width: root.iconSizeLarge
                height: root.iconSizeLarge
                source: root.iconSourceFor(iconRoot.app)
                asynchronous: true
                smooth: true
                mipmap: true
                visible: status === Image.Ready
            }

            DankIcon {
                anchors.centerIn: parent
                name: iconRoot.app?.fallbackIcon || "apps"
                size: root.iconSizeLarge
                color: Theme.widgetTextColor
                visible: !iconImage.visible
            }

            Rectangle {
                width: 7
                height: 7
                radius: 3.5
                anchors.right: parent.right
                anchors.rightMargin: 1
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 1
                color: Theme.primary
                border.width: 1
                border.color: Theme.widgetBaseBackgroundColor
            }
        }
    }

    horizontalBarPill: Component {
        Row {
            spacing: Theme.spacingXS

            Repeater {
                model: root.runningApps
                delegate: Loader {
                    sourceComponent: appIconComponent
                    onLoaded: item.app = modelData
                }
            }
        }
    }

    verticalBarPill: Component {
        Column {
            spacing: Theme.spacingXS

            Repeater {
                model: root.runningApps
                delegate: Loader {
                    sourceComponent: appIconComponent
                    onLoaded: item.app = modelData
                }
            }
        }
    }

    popoutContent: Component {
        PopoutComponent {
            id: popoutRoot

            headerText: "Background Apps"
            detailsText: root.runningApps.length === 0 ? "No configured background apps are running." : "Terminate a running background app."
            showCloseButton: true

            Column {
                width: parent.width
                spacing: Theme.spacingS

                Repeater {
                    model: root.runningApps

                    StyledRect {
                        width: parent.width
                        height: appRow.implicitHeight + Theme.spacingM * 2
                        radius: Theme.cornerRadius
                        color: Theme.surfaceContainerHigh

                        Row {
                            id: appRow
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.leftMargin: Theme.spacingM
                            anchors.rightMargin: Theme.spacingM
                            spacing: Theme.spacingM

                            Loader {
                                sourceComponent: appIconComponent
                                anchors.verticalCenter: parent.verticalCenter
                                onLoaded: item.app = modelData
                            }

                            Column {
                                width: Math.max(120, parent.width - killButton.width - forceButton.width - 84)
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: Theme.spacingXS

                                StyledText {
                                    width: parent.width
                                    text: modelData.name
                                    font.pixelSize: Theme.fontSizeMedium
                                    color: Theme.surfaceText
                                    elide: Text.ElideRight
                                }

                                StyledText {
                                    width: parent.width
                                    text: modelData.pids.length + " process" + (modelData.pids.length === 1 ? "" : "es")
                                    font.pixelSize: Theme.fontSizeSmall
                                    color: Theme.surfaceVariantText
                                    elide: Text.ElideRight
                                }
                            }

                            DankButton {
                                id: killButton
                                text: "Kill"
                                iconName: "close"
                                buttonHeight: 32
                                horizontalPadding: Theme.spacingM
                                anchors.verticalCenter: parent.verticalCenter
                                onClicked: root.terminateApp(modelData, false)
                            }

                            DankButton {
                                id: forceButton
                                text: "Force"
                                iconName: "dangerous"
                                buttonHeight: 32
                                horizontalPadding: Theme.spacingM
                                backgroundColor: Theme.error
                                textColor: Theme.onError
                                anchors.verticalCenter: parent.verticalCenter
                                onClicked: root.terminateApp(modelData, true)
                            }
                        }
                    }
                }
            }
        }
    }

    popoutWidth: 460
    popoutHeight: Math.max(160, Math.min(420, 96 + runningApps.length * 72))
}
