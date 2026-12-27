//@ pragma UseQApplication
pragma ComponentBehavior: Bound
import QtQuick
import "modules/core"
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import "modules/dashboard"

import "modules/frame"
import "modules/productivity"
import "modules/launcher"

ShellRoot {
    id: shell
    readonly property alias hubModel: productivity
    HubStore { id: productivity }
    readonly property int railWidth: Style.railWidth
    Variants {
        model: Style.followLock ? [Style.stillLock ? "static" : "auto"] : []
        Process {
            required property string modelData
            running: true
            command: ["python3", "-B", decodeURIComponent(Qt.resolvedUrl("modules/core/lock_wallpaper.py").toString().replace(/^file:\/\//, "")),
                      "--watch", modelData, Quickshell.screens[0]?.name ?? ""]
            stdout: SplitParser { onRead: line => Style.lockStatus = line }
        }
    }
    property bool launcherShortcutPulse: false
    property bool shortcutHelperRunning: true
    property string shortcutStatus: "Starting…"
    property string shortcutDetail: ""
    Process {
        running: shell.shortcutHelperRunning
        command: ["python3", decodeURIComponent(Qt.resolvedUrl("modules/launcher/global_shortcut.py").toString().replace(/^file:\/\//, ""))]
        stdout: SplitParser {
            onRead: line => {
                try {
                    const message = JSON.parse(line)
                    if (message.status === "pressed") shell.launcherShortcutPulse = !shell.launcherShortcutPulse
                    else if (message.status === "ready") {
                        shell.shortcutStatus = "Ready"
                        shell.shortcutDetail = ""
                    }
                    else if (message.status === "conflict") {
                        shell.shortcutStatus = "KDE shortcut conflict"
                        shell.shortcutDetail = message.detail || ("KDE binding data: " + JSON.stringify(message.current || []))
                        console.warn("Ctrl+Meta+Space is already assigned in KDE; Raniel Shell left that binding unchanged.")
                    } else if (message.status === "unavailable") {
                        shell.shortcutStatus = "KDE shortcut service unavailable"
                        shell.shortcutDetail = message.detail || "No D-Bus error details were returned."
                        console.warn("Raniel Shell could not register its KDE global shortcut: " + message.detail)
                    }
                } catch (error) { console.warn("Invalid KGlobalAccel response: " + line) }
            }
        }
        onExited: shell.shortcutHelperRunning = false
    }
    Workspaces { id: desktops }
    Events { id: feed; spaces: desktops; serverMode: Quickshell.env("RANIEL_NOTIFICATIONS") !== "0" }
    Catalog { id: catalogModel }
    Variants {
        model: Quickshell.screens
        PanelWindow {
            required property var modelData
            screen: modelData
            anchors { top: true; bottom: true; left: true }
            implicitWidth: shell.railWidth
            exclusiveZone: shell.railWidth
            color: "transparent"
            WlrLayershell.namespace: "raniel-sidebar"
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            mask: Region {}
        }
    }

    Variants {
        model: Quickshell.screens
        PanelWindow {
            required property var modelData
            id: overlay
            screen: modelData
            anchors { top: true; left: true; right: true; bottom: true }
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "raniel-shell"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: hub.opened && !hub.pinned ? WlrKeyboardFocus.Exclusive
                : hub.opened || launcher.expanded || powerDialog.expanded
                ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

            // KWin may shorten the exclusive sidebar for an existing top panel.
            // Draw the rail here so it always spans the full output.
            property string trayTipText: ""
            property real trayTipY: 0
            property bool trayTipVisible: false
            Rectangle {
                id: rail
                width: shell.railWidth
                height: parent.height
                color: Style.surface
                Sidebar {
                    anchors.fill: parent
                    workspaces: desktops
                    onPowerRequested: powerDialog.expanded = true
                    onLogoClicked: launcher.expanded = !launcher.expanded
                    onDesktopHovered: (number, centerY) => pagerPopup.show(number, centerY)
                    onAppHovered: (entry, centerY) => pagerPopup.showApp(entry, centerY)
                    onAppActivated: pagerPopup.closeNow()
                    onDesktopHoverEnded: pagerPopup.leaveRail()
                    onTrayHovered: (label, centerY) => {
                        overlay.trayTipText = label
                        overlay.trayTipY = centerY
                        overlay.trayTipVisible = true
                    }
                    onTrayHoverEnded: overlay.trayTipVisible = false
                }
            }

            // Decorative shoulders and the desktop border pass clicks through.
            mask: OverlayMask {
                hubPanel: hub
                sidebar: rail
                rightPanel: notices
                leftPanel: controls
                topPanel: dashboard
                bottomPanel: launcher
                powerMenu: powerDialog
                pagerPreview: pagerPopup
            }
            Item {
                anchors.fill: parent
                anchors.leftMargin: shell.railWidth
                Launcher {
                    id: launcher
                    onExpandedChanged: if (expanded && hub.opened) hub.close()
                    catalog: catalogModel
                    instant: dashboard.reducedMotion
                }
                Connections {
                    target: shell
                    enabled: overlay.modelData === Quickshell.screens[0]
                    function onLauncherShortcutPulseChanged() {
                        if (hub.opened) hub.close()
                        launcher.expanded = !launcher.expanded
                    }
                }
                Dashboard {
                    id: dashboard
                    productivity: shell.hubModel
                    visible: !hub.occupied
                    enabled: !hub.occupied
                    workspaces: desktops
                    shortcutStatus: shell.shortcutStatus
                    shortcutDetail: shell.shortcutDetail
                    anchors.horizontalCenter: parent.horizontalCenter
                }
                Osd {
                    instant: dashboard.reducedMotion
                }
            }
            Hub {
                id: hub
                store: productivity
                leftClearance: shell.railWidth + 12
                enabled: !powerDialog.expanded
                onOpenedChanged: if (opened) {
                    dashboard.expanded = false
                    notices.expanded = false
                    launcher.close()
                }
                Connections {
                    target: productivity
                    enabled: overlay.modelData === Quickshell.screens[0]
                    function onToggle() { if (hub.enabled) hub.toggle() }
                }
            }
            Notifications {
                id: notices
                visible: !hub.occupied
                enabled: !hub.occupied
                events: feed
                previewEnabled: !hub.occupied && overlay.modelData === Quickshell.screens[0]
            }
            QuickControls {
                id: controls
                railWidth: shell.railWidth
                events: feed
                instant: dashboard.reducedMotion
            }
            PagerPreview {
                id: pagerPopup
                railWidth: shell.railWidth
                workspaces: desktops
                instant: dashboard.reducedMotion
            }
            Rectangle {
                z: 40
                x: shell.railWidth + 8
                y: Math.max(12, Math.min(overlay.height - height - 12, Math.round(overlay.trayTipY - height / 2)))
                width: Math.min(240, trayTipLabel.implicitWidth + 22)
                height: 30
                radius: 10
                color: Style.surface
                border.width: 1
                border.color: Style.edgeLine
                opacity: overlay.trayTipVisible ? 1 : 0
                visible: opacity > 0.01
                Behavior on opacity { enabled: !dashboard.reducedMotion; NumberAnimation { duration: Style.duration(Style.microMs) } }
                Text {
                    id: trayTipLabel
                    anchors.centerIn: parent
                    width: Math.min(218, implicitWidth)
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                    text: overlay.trayTipText
                    color: Style.text
                    font { family: Style.fontFamily; pixelSize: Style.small; bold: true }
                }
            }
            PowerMenu { id: powerDialog }
        }
    }
}
