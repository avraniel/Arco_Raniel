pragma ComponentBehavior: Bound
import QtQuick
import "../core"
import "."

Item {
    id: root
    required property date now
    required property var metrics
    required property var player
    required property bool reducedMotion
    required property bool active
    required property var workspaces
    signal mediaRequested()
    readonly property real leftW: width * 0.23
    readonly property real centerW: width * 0.34
    readonly property real statusW: width * 0.17
    readonly property real playerX: width * 0.77

    Weather {
        width: root.leftW; height: 100; active: root.active
    }
    Rectangle {
        x: 0; y: 110; width: root.leftW; height: parent.height - y
        radius: Style.radius + 3; color: Style.card
        Column {
            anchors.centerIn: parent; spacing: 5
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDate(root.now, "dddd").toUpperCase(); color: Style.muted; font.family: Style.fontFamily; font.letterSpacing: 3; font.pixelSize: Style.small }
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatTime(root.now, "hh:mm"); color: Style.text; font.family: Style.fontFamily; font.pixelSize: Math.min(parent.parent.width * 0.22, 42); font.bold: true }
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDate(root.now, "d MMM yyyy"); color: Style.accent; font.family: Style.fontFamily; font.pixelSize: Style.small }
        }
    }
    Rectangle {
        x: root.width * 0.24; width: root.centerW; height: 100
        radius: Style.radius + 3; color: Style.card
        Row {
            anchors.fill: parent; anchors.margins: 12; spacing: 12
            Rectangle {
                width: 68; height: 68; radius: 18; anchors.verticalCenter: parent.verticalCenter
                border.width: 1; border.color: Style.edgeLine
                gradient: Gradient {
                    GradientStop { position: 0.0; color: Qt.rgba(Style.accent.r, Style.accent.g, Style.accent.b, 0.30) }
                    GradientStop { position: 1.0; color: Style.selected }
                }
                Text {
                    anchors.centerIn: parent
                    text: "R"
                    color: Style.accent
                    font { family: Style.logoFont; pixelSize: 36; bold: true }
                }
            }
            Column {
                anchors.verticalCenter: parent.verticalCenter; spacing: 7
                Text { text: "⌂  " + root.workspaces.label; color: Style.text; font.family: Style.fontFamily; font.pixelSize: Style.small }
                Text { text: "▣  " + (root.workspaces.count || 1) + " virtual desktops"; color: Style.muted; font.family: Style.fontFamily; font.pixelSize: Style.small }
                Text { text: "◷  Plasma Wayland"; color: Style.muted; font.family: Style.fontFamily; font.pixelSize: Style.small }
            }
        }
    }
    Rectangle {
        x: root.width * 0.59; width: root.statusW; height: 100
        radius: Style.radius + 3; color: Style.card
        Column {
            anchors.centerIn: parent; spacing: 7
            Text { text: "✦  Raniel Shell"; color: Style.accent; font.family: Style.fontFamily; font.bold: true; font.pixelSize: Style.small }
            Text { text: "CPU  " + (root.metrics.cpu ?? "—") + "%"; color: Style.text; font.family: Style.fontFamily; font.pixelSize: Style.small }
            Text { text: "RAM  " + (root.metrics.ram ?? "—") + "%"; color: Style.text; font.family: Style.fontFamily; font.pixelSize: Style.small }
            Text { text: "Net  ↓" + (root.metrics.down ?? 0) + " B/s"; color: Style.muted; font.family: Style.fontFamily; font.pixelSize: 9 }
        }
    }
    Rectangle {
        x: root.width * 0.24; y: 110; width: root.centerW; height: parent.height - y
        radius: Style.radius + 3; color: Style.card
        Column {
            anchors.fill: parent; anchors.margins: 12; spacing: 8
            Text { text: Qt.formatDate(root.now, "MMMM yyyy"); color: Style.text; font.family: Style.fontFamily; font.bold: true }
            Grid {
                width: parent.width; height: parent.height - 30; columns: 7; rowSpacing: 2
                Repeater {
                    model: 49
                    Text {
                        required property int index
                        readonly property int firstDay: new Date(root.now.getFullYear(), root.now.getMonth(), 1).getDay()
                        readonly property int day: index - 7 - firstDay + 1
                        width: parent.width / 7; height: parent.height / 7
                        horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                        text: index < 7 ? "SMTWTFS"[index] : (day > 0 && day <= new Date(root.now.getFullYear(), root.now.getMonth() + 1, 0).getDate() ? day : "")
                        color: index < 7 || day === root.now.getDate() ? Style.accent : Style.text
                        font.family: Style.fontFamily; font.pixelSize: Style.small; font.bold: day === root.now.getDate()
                    }
                }
            }
        }
    }
    Rectangle {
        x: root.width * 0.59; y: 110; width: root.statusW; height: parent.height - y
        radius: Style.radius + 3; color: Style.card
        Row {
            anchors.fill: parent; anchors.margins: 12; spacing: 8
            Repeater {
                model: [{ title: "CPU", value: root.metrics.cpu }, { title: "RAM", value: root.metrics.ram }, { title: "GPU", value: root.metrics.gpu }]
                Column {
                    id: usageBar
                    required property var modelData
                    width: (parent.width - 16) / 3; height: parent.height
                    Item {
                        width: parent.width; height: parent.height - 22
                        Rectangle {
                            anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter
                            width: 14; height: parent.height; radius: 7; color: Style.raised
                            Rectangle {
                                anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter
                                width: parent.width; height: parent.height * Math.max(0, Math.min(1, (usageBar.modelData.value ?? 0) / 100)); radius: 7; color: Style.accent
                                Behavior on height { NumberAnimation { duration: Style.duration(320); easing.type: Easing.OutCubic } }
                            }
                        }
                    }
                    Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: usageBar.modelData.title; color: Style.muted; font.family: Style.fontFamily; font.pixelSize: 9 }
                }
            }
        }
    }
    Player {
        x: root.playerX; width: parent.width - x; height: parent.height
        player: root.player; instant: root.reducedMotion; compact: true
        active: root.active
        TapHandler {
            onTapped: if (point.position.y < parent.height / 2) root.mediaRequested()
        }
    }
}
