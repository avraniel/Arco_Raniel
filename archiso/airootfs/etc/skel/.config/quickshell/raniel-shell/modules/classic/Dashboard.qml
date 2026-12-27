pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes
import Quickshell.Io
import Quickshell.Services.Mpris

Item {
    id: root
    property bool expanded: false
    property int tab: 3
    
    property bool reducedMotion: false
    property int durationMs: 380
    property int curve: Easing.OutQuart
    property real progress: expanded ? 1 : 0
    readonly property real t: Math.max(0, Math.min(1.05, progress))
    readonly property int corner: Math.min(22, Math.floor((height - 8) / 2))
    readonly property real edge: (parent.width - width) / 2
    property date now: new Date()
    readonly property var player: Mpris.players.values[0] ?? null
    property string memoryText: "Reading system data…"
    property string desktop: "Checking KWin…"

    readonly property int pageHeight: [388, 332, 286, 472][tab]
    property real bodyHeight: pageHeight
    Behavior on bodyHeight {
        enabled: !root.reducedMotion
        NumberAnimation { duration: 280; easing.type: Easing.InOutCubic }
    }
    width: Math.round(Math.min(parent.width - 80, Math.max(640, Math.min(900, parent.width * 0.46))))
    height: 8 + Math.round((bodyHeight - 8) * t)

    HoverHandler {
        onHoveredChanged: {
            if (hovered) {
                closeDelay.stop()
                root.expanded = true
            } else closeDelay.restart()
        }
    }
    Timer {
        id: closeDelay
        interval: 220
        onTriggered: root.expanded = false
    }

    Behavior on progress {
        enabled: !root.reducedMotion
        NumberAnimation {
            duration: root.durationMs
            easing.type: root.curve
            easing.overshoot: 0.85
        }
    }

    // One contour spans the output. The top closure sits outside the surface.
    Shape {
        x: -root.edge
        width: root.parent.width
        height: root.parent.height
        ShapePath {
            fillColor: "#111116"
            strokeColor: "#a6404a"
            strokeWidth: 1
            startX: 0
            startY: 22
            PathQuad { controlX: 0; controlY: 8; x: 19; y: 8 }
            PathLine { x: root.edge - 20 * root.t; y: 8 }
            PathQuad { controlX: root.edge; controlY: 8; x: root.edge; y: 8 + 13 * root.t }
            PathLine { x: root.edge; y: root.height - root.corner }
            PathArc { x: root.edge + root.corner; y: root.height; radiusX: root.corner; radiusY: root.corner; direction: PathArc.Counterclockwise }
            PathLine { x: root.edge + root.width - root.corner; y: root.height }
            PathArc { x: root.edge + root.width; y: root.height - root.corner; radiusX: root.corner; radiusY: root.corner; direction: PathArc.Counterclockwise }
            PathLine { x: root.edge + root.width; y: 8 + 13 * root.t }
            PathQuad { controlX: root.edge + root.width; controlY: 8; x: root.edge + root.width + 20 * root.t; y: 8 }
            PathLine { x: root.parent.width - 19; y: 8 }
            PathQuad { controlX: root.parent.width - 8; controlY: 8; x: root.parent.width - 8; y: 22 }
            PathLine { x: root.parent.width - 8; y: root.parent.height - 22 }
            PathQuad { controlX: root.parent.width - 8; controlY: root.parent.height - 8; x: root.parent.width - 19; y: root.parent.height - 8 }
            PathLine { x: 19; y: root.parent.height - 8 }
            PathQuad { controlX: 0; controlY: root.parent.height - 8; x: 3; y: root.parent.height - 22 }
            PathLine { x: 0; y: 22 }
            // Separate outer loop leaves the desktop transparent (odd-even fill).
            PathMove { x: -1; y: -2 }
            PathLine { x: -1; y: root.parent.height + 2 }
            PathLine { x: root.parent.width + 1; y: root.parent.height + 2 }
            PathLine { x: root.parent.width + 1; y: -2 }
            PathLine { x: -1; y: -2 }
        }
    }

    Timer {
        running: true
        repeat: true
        interval: 1000
        onTriggered: root.now = new Date()
    }
    Timer {
        id: refresh
        running: root.expanded && root.tab === 1
        repeat: true
        triggeredOnStart: true
        interval: 2500
        onTriggered: {
            if (!stats.running) stats.running = true
        }
    }
    Process {
        id: stats
        command: ["awk", "/^MemTotal:/ {total=$2} /^MemAvailable:/ {avail=$2} END {printf \"%.1f GiB used   /   %.1f GiB\", (total-avail)/1048576,total/1048576}", "/proc/meminfo"]
        stdout: StdioCollector { onStreamFinished: root.memoryText = text || "Memory unavailable" }
    }
    MouseArea {
        anchors.fill: parent
        onClicked: root.expanded = !root.expanded
    }
    Item {
        anchors.fill: parent
        anchors.leftMargin: 16
        anchors.rightMargin: 16
        anchors.bottomMargin: 14
        clip: true
        visible: root.height > 24
        Item {
            width: parent.width
            height: root.bodyHeight - 14
            anchors.bottom: parent.bottom
            Row {
                width: parent.width
                height: 74
                Repeater {
                    model: ["Dashboard", "Media", "Performance", "Workspaces"]
                    Rectangle {
                        id: button
                        required property int index
                        required property string modelData
                        readonly property int page: (index + 3) % 4
                        width: parent.width / 4
                        height: 68
                        radius: 14
                        color: hit.containsMouse ? "#29232b" : "transparent"
                        Text {
                            anchors.centerIn: parent
                            horizontalAlignment: Text.AlignHCenter
                            text: ["◫", "♫", "◴", "▦"][button.index] + "\n" + button.modelData
                            color: root.tab === button.page ? "#ff969e" : "#dfd9dd"
                            font.pixelSize: 14
                        }
                        MouseArea {
                            id: hit
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: root.tab = button.page
                        }
                    }
                }
            }
            Rectangle {
                y: 66
                width: parent.width / 4
                x: ((root.tab + 1) % 4) * width
                height: 3
                radius: 2
                color: "#ff8992"
                Behavior on x {
                    enabled: !root.reducedMotion
                    NumberAnimation { duration: 240; easing.type: Easing.OutCubic }
                }
            }
            Item {
                id: page
                y: 82
                width: parent.width
                height: parent.height - y
                clip: true
                Connections {
                    target: root
                    function onTabChanged() { if (!root.reducedMotion) reveal.restart() }
                }
                NumberAnimation {
                    id: reveal
                    target: page
                    property: "opacity"
                    from: 0.2
                    to: 1
                    duration: 220
                }
                Rectangle {
                    width: root.tab === 3 ? parent.width * 0.65 : parent.width
                    height: parent.height
                    radius: 18
                    color: "#231f27"
                    Column {
                        anchors.centerIn: parent
                        width: parent.width - 24
                        spacing: 12
                        Text {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                            color: "#fff3f4"
                            font { pixelSize: root.tab === 3 ? 40 : 24; bold: true }
                            text: [root.player?.trackTitle || "No track", root.memoryText, root.desktop, Qt.formatTime(root.now, "hh:mm")][root.tab]
                        }
                        Text {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                            color: "#efa8af"
                            text: [root.player?.trackArtist || "Media", "System memory", "Virtual desktops", Qt.formatDate(root.now, "dddd, d MMMM yyyy")][root.tab]
                        }
                        Grid {
                            visible: root.tab === 3
                            width: parent.width
                            columns: 7
                            Repeater {
                                model: 49
                                Text {
                                    required property int index
                                    readonly property int day: index - 6 - new Date(root.now.getFullYear(), root.now.getMonth(), 1).getDay()
                                    width: parent.width / 7
                                    height: 32
                                    horizontalAlignment: Text.AlignHCenter
                                    text: index < 7 ? "SMTWTFS"[index] : day > 0 && day <= new Date(root.now.getFullYear(), root.now.getMonth() + 1, 0).getDate() ? day : ""
                                    color: day === root.now.getDate() || index < 7 ? "#ff8992" : "#f2edf1"
                                    font.bold: day === root.now.getDate()
                                }
                            }
                        }
                    }
                }
                Rectangle {
                    anchors.right: parent.right
                    width: parent.width * 0.35 - 12
                    height: parent.height
                    radius: 18
                    color: "#33252c"
                    visible: root.tab === 3
                    Column {
                        anchors.centerIn: parent
                        width: parent.width - 24
                        spacing: 18
                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: Math.min(132, parent.width)
                            height: width
                            radius: width / 2
                            color: "#612c39"
                            Text { anchors.centerIn: parent; text: "♫"; color: "#ffadb5"; font.pixelSize: 46 }
                        }
                        Text {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                            text: root.player?.trackTitle || "No track"
                            color: "#ffedf0"
                        }
                    }
                    MouseArea { anchors.fill: parent; onClicked: root.tab = 0 }
                }
                MouseArea {
                    anchors.fill: parent
                    visible: root.tab === 0 && !!root.player?.canTogglePlaying
                    onClicked: root.player?.togglePlaying()
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 28
                        color: "#ff8992"
                        text: root.player?.isPlaying ? "Ⅱ   Pause" : "▶   Play"
                    }
                }
            }
        }
    }
}
