pragma ComponentBehavior: Bound
import QtQuick
import "../core"
import Quickshell
import Quickshell.Networking
import Quickshell.Services.UPower

Item {
    id: rail
    required property Workspaces workspaces
    signal powerRequested()
    signal logoClicked()
    signal desktopHovered(int number, real centerY)
    signal desktopHoverEnded()
    signal appHovered(var entry, real centerY)
    signal appActivated()
    signal trayHovered(string label, real centerY)
    signal trayHoverEnded()
    property date now: new Date()
    Timer { running: true; repeat: true; interval: 15000; onTriggered: rail.now = new Date() }

    Rectangle {
        id: logoBadge
        anchors.horizontalCenter: parent.horizontalCenter
        y: 10
        width: 34
        height: 34
        radius: Math.min(12, Math.max(8, Math.floor(Style.corner / 2)))
        scale: logoHit.pressed ? 0.92 : logoHit.containsMouse ? 1.07 : 1.0
        Behavior on scale { NumberAnimation { duration: Style.duration(Style.microMs); easing.type: Easing.OutCubic } }
        gradient: Gradient {
            orientation: Gradient.Vertical
            GradientStop { position: 0.0; color: logoHit.containsMouse ? Style.accent : Qt.rgba(Style.accent.r, Style.accent.g, Style.accent.b, 0.28) }
            GradientStop { position: 1.0; color: logoHit.containsMouse ? Qt.rgba(Style.accent.r, Style.accent.g, Style.accent.b, 0.85) : Style.selected }
        }
        border.width: 1
        border.color: logoHit.containsMouse ? Style.accent : Style.edgeLine
        Behavior on border.color { ColorAnimation { duration: Style.duration(Style.microMs) } }

        Image {
            anchors.fill: parent
            anchors.margins: 2
            source: "arco-raniel-logo.png"
            sourceSize: Qt.size(96, 96)
            fillMode: Image.PreserveAspectFit
        }
        MouseArea {
            id: logoHit
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: rail.logoClicked()
        }
    }
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        id: workspacePanel
        y: 54
        width: 38
        height: Math.max(0, Math.min(rail.height / 2 - 120, list.contentHeight + 12))
        radius: 19
        color: Style.card
        ListView {
            id: list
            anchors.fill: parent
            anchors.margins: 6
            clip: true
            model: rail.workspaces.count
            currentIndex: rail.workspaces.current - 1
            highlightMoveDuration: Style.duration(Style.microMs)
            highlightMoveVelocity: -1
            highlight: Item {
                width: 26; height: 34
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 2
                    width: 26; height: 26; radius: 13
                    color: Style.accent
                }
            }
            delegate: Item {
                id: cell
                required property int index
                readonly property int dotCount: Math.min(3, rail.workspaces.windowCountForDesktop(cell.index + 1))
                width: 26
                height: 34
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 2
                    width: 26
                    height: 26
                    radius: 13
                    color: !cell.ListView.isCurrentItem && cellHover.hovered ? Style.raised : "transparent"
                    Behavior on color { ColorAnimation { duration: Style.duration(Style.microMs) } }
                    Text {
                        font.family: Style.fontFamily
                        anchors.centerIn: parent
                        text: cell.index + 1
                        color: cell.ListView.isCurrentItem ? Style.ink : Style.text
                        font.bold: true
                    }
                }
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 29
                    height: 3
                    spacing: 2
                    visible: cell.dotCount > 0
                    Repeater {
                        model: cell.dotCount
                        Rectangle {
                            width: 3; height: 3; radius: 1.5
                            color: cell.ListView.isCurrentItem ? Style.accent : Style.muted
                            opacity: cell.ListView.isCurrentItem ? 1.0 : 0.78
                        }
                    }
                }
                HoverHandler {
                    id: cellHover
                    onHoveredChanged: {
                        if (hovered) {
                            const pt = cell.mapToItem(rail, cell.width / 2, cell.height / 2)
                            rail.desktopHovered(cell.index + 1, pt.y)
                        } else {
                            rail.desktopHoverEnded()
                        }
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: rail.workspaces.activate(cell.index + 1)
                }
            }
        }
    }
    RunningApps {
        id: runningApps
        anchors.horizontalCenter: parent.horizontalCenter
        width: 38
        y: codex.visible ? codex.y + codex.height + 8 : workspacePanel.y + workspacePanel.height + 6
        height: Math.max(0, Math.min(contentHeight, statusColumn.y - y - 10))
        onPreview: (entry, centerY) => rail.appHovered(entry, y + centerY)
        onLeave: rail.desktopHoverEnded()
        onActivated: rail.appActivated()
    }
    CodexCard {
        x: rail.width + 8
        y: Math.max(8, Math.min(codex.y, rail.height - height - 8))
        usage: codex.usage
        expanded: codex.expanded
    }
    CodexStatus {
        id: codex
        anchors.horizontalCenter: parent.horizontalCenter
        y: workspacePanel.y + workspacePanel.height + 10
        visible: y + height + 6 <= statusColumn.y - 44
        onShowTip: label => rail.trayHovered(label, y + height / 2)
        onHideTip: rail.trayHoverEnded()
    }
    Item {
        id: desktopTitleWrap
        anchors.centerIn: parent
        visible: Style.showLabel && y > runningApps.y + runningApps.height + 4 && y + height < statusColumn.y
        width: rail.width
        height: Math.max(56, desktopTitle.implicitWidth + 28)
        Rectangle {
            anchors.centerIn: parent
            width: 24
            height: desktopTitle.implicitWidth + 16
            radius: 12
            color: titleHover.hovered && rail.workspaces.current > 0 ? Style.raised : "transparent"
            border.width: titleHover.hovered && rail.workspaces.current > 0 ? 1 : 0
            border.color: Style.edgeLine
            Behavior on color { ColorAnimation { duration: Style.duration(Style.microMs) } }
        }
        Text {
            id: desktopTitle
            font.family: Style.fontFamily
            anchors.centerIn: parent
            rotation: 90
            text: rail.workspaces.current ? "Desktop " + rail.workspaces.current : "KWin unavailable"
            color: titleHover.hovered && rail.workspaces.current > 0 ? Style.accent : Style.muted
            Behavior on color { ColorAnimation { duration: Style.duration(Style.microMs) } }
            font { pixelSize: 13; letterSpacing: 1.4 }
        }
        HoverHandler {
            id: titleHover
            enabled: desktopTitleWrap.visible && rail.workspaces.current > 0
            onHoveredChanged: {
                if (hovered && rail.workspaces.current > 0) {
                    const pt = desktopTitleWrap.mapToItem(rail, desktopTitleWrap.width / 2, desktopTitleWrap.height / 2)
                    rail.desktopHovered(rail.workspaces.current, pt.y)
                } else {
                    rail.desktopHoverEnded()
                }
            }
        }
        MouseArea {
            anchors.fill: parent
            enabled: rail.workspaces.current > 0
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                const pt = desktopTitleWrap.mapToItem(rail, desktopTitleWrap.width / 2, desktopTitleWrap.height / 2)
                rail.workspaces.refreshWindows()
                rail.desktopHovered(rail.workspaces.current, pt.y)
            }
        }
    }
    Column {
        id: statusColumn
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 20
        spacing: 16
        SysTray {
            id: tray
            anchors.horizontalCenter: parent.horizontalCenter
            onItemHovered: (label, localY) => {
                const pt = tray.mapToItem(rail, 0, localY)
                rail.trayHovered(label, pt.y)
            }
            onItemHoverEnded: rail.trayHoverEnded()
        }
        Text {
            font.family: Style.fontFamily
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatTime(rail.now, "hh\nmm")
            color: Style.text
            font { pixelSize: Style.heading; bold: true }
        }
        StatusIcon {
            available: Networking.backend !== NetworkBackendType.None
            iconName: Networking.wifiEnabled ? "network-wireless" : "network-wireless-offline"
            fallback: Networking.wifiEnabled ? "WiFi" : "Off"
        }
        StatusIcon {
            available: UPower.displayDevice?.ready ?? false
            iconName: UPower.onBattery ? "battery" : "ac-adapter"
            fallback: UPower.onBattery ? "BAT" : "AC"
        }
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 36; height: 34; radius: 13
            color: powerHit.containsMouse ? Style.raised : Style.card
            border.color: powerHit.containsMouse ? Style.accent : "transparent"
            Text { anchors.centerIn: parent; text: "⏻"; color: Style.accent; font.pixelSize: 22 }
            MouseArea {
                id: powerHit
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: rail.powerRequested()
            }
        }
    }

    component StatusIcon: Item {
        required property bool available
        required property string iconName
        required property string fallback
        anchors.horizontalCenter: parent.horizontalCenter
        width: 36
        height: 20
        Rectangle {
            anchors.centerIn: parent
            width: 26; height: 23; radius: 8
            color: Style.shadow
        }
        Image {
            id: icon
            anchors.centerIn: parent
            sourceSize: Qt.size(20, 20)
            Behavior on opacity { NumberAnimation { duration: Style.duration(Style.microMs) } }
            opacity: status === Image.Ready ? 1 : 0
            source: parent.available ? Quickshell.iconPath(parent.iconName) : ""
        }
        Text {
            font.family: Style.fontFamily
            anchors.centerIn: parent
            visible: icon.status !== Image.Ready
            text: parent.available ? parent.fallback : "—"
            color: Style.accent
            font.pixelSize: Style.small
        }
    }
}
