pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes
import Quickshell.Io
import Quickshell.Services.Mpris

Item {
    id: root
    property bool expanded: false
    property int tab: 3
    onTabChanged: if (expanded && (tab === 1 || tab === 2)) refresh.restart()
    property bool reducedMotion: false
    property int durationMs: 380
    property int curve: Easing.OutBack
    property real progress: expanded ? 1 : 0
    readonly property real t: Math.max(0, Math.min(1.05, progress))
    readonly property int corner: Math.round(14 + 12 * t)
    readonly property real edge: (parent.width - width) / 2
    property date now: new Date()
    readonly property var player: Mpris.players.values[0] ?? null
    property string memoryText: "Reading system data…"
    property string desktop: "Checking KWin…"

    width: Math.round(Math.min(parent.width - 48, 168 + (Math.min(600, parent.width - 80) - 168) * t))
    height: Math.round(38 + 208 * t)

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
        height: root.height + 1
        ShapePath {
            fillColor: "#111116"
            strokeColor: "#a6404a"
            strokeWidth: 1
            startX: -1
            startY: -2
            PathLine { x: -1; y: 22 }
            PathQuad { controlX: 0; controlY: 3; x: 19; y: 3 }
            PathLine { x: root.edge - 20; y: 3 }
            PathQuad { controlX: root.edge; controlY: 3; x: root.edge; y: 21 }
            PathLine { x: root.edge; y: root.height - root.corner }
            PathArc { x: root.edge + root.corner; y: root.height; radiusX: root.corner; radiusY: root.corner; direction: PathArc.Counterclockwise }
            PathLine { x: root.edge + root.width - root.corner; y: root.height }
            PathArc { x: root.edge + root.width; y: root.height - root.corner; radiusX: root.corner; radiusY: root.corner; direction: PathArc.Counterclockwise }
            PathLine { x: root.edge + root.width; y: 21 }
            PathQuad { controlX: root.edge + root.width; controlY: 3; x: root.edge + root.width + 20; y: 3 }
            PathLine { x: root.parent.width - 19; y: 3 }
            PathQuad { controlX: root.parent.width; controlY: 3; x: root.parent.width + 1; y: 22 }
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
        running: root.expanded && (root.tab === 1 || root.tab === 2)
        repeat: true
        triggeredOnStart: true
        interval: 2500
        onTriggered: {
            const reader = root.tab === 1 ? stats : desktops
            if (!reader.running) reader.running = true
        }
    }
    Process {
        id: stats
        command: ["awk", "/^MemTotal:/ {total=$2} /^MemAvailable:/ {avail=$2} END {printf \"%.1f GiB used   /   %.1f GiB\", (total-avail)/1048576,total/1048576}", "/proc/meminfo"]
        stdout: StdioCollector { onStreamFinished: root.memoryText = text || "Memory unavailable" }
    }
    Process {
        id: desktops
        command: ["sh", "-c", "current=$(qdbus6 org.kde.KWin /KWin currentDesktop) && count=$(qdbus6 org.kde.KWin /VirtualDesktopManager org.kde.KWin.VirtualDesktopManager.count) && echo \"Desktop $current of $count\""]
        stdout: StdioCollector { onStreamFinished: root.desktop = text.trim() || "KWin unavailable" }
    }

    MouseArea {
        anchors.fill: parent
        onClicked: root.expanded = !root.expanded
    }
    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 10
        text: "●    " + Qt.formatTime(root.now, "hh:mm") + (root.expanded ? "    ⌃" : "    ⌄")
        color: "#ff8992"
        font { pixelSize: 14; bold: true }
    }
    Item {
        x: root.corner
        y: 45
        width: root.width - 2 * x
        height: Math.max(0, root.height - y - root.corner)
        clip: true
        opacity: Math.min(1, Math.max(0, (root.t - 0.56) / 0.44))
        visible: opacity > 0
        enabled: root.expanded
        Row {
            width: parent.width
            Repeater {
                model: ["Media", "Resources", "Workspaces", "Clock"]
                Rectangle {
                    required property int index
                    required property string modelData
                    width: parent.width / 4
                    height: 34
                    radius: 12
                    color: root.tab === index ? "#692632" : hit.containsMouse ? "#292930" : "transparent"
                    Text {
                        anchors.centerIn: parent
                        width: parent.width - 6
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                        text: parent.modelData
                        color: "#fff1f2"
                        font.pixelSize: 13
                    }
                    MouseArea {
                        id: hit
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: root.tab = parent.index
                    }
                }
            }
        }
        Text {
            y: 64
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            textFormat: Text.PlainText
            color: "#faf7fa"
            font { pixelSize: root.tab === 3 ? 42 : 24; bold: true }
            text: [root.player?.trackTitle || "No track", root.memoryText, root.desktop, Qt.formatTime(root.now, "hh:mm:ss")][root.tab]
        }
        Text {
            y: 128
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            textFormat: Text.PlainText
            color: "#d8adb2"
            text: [(root.player?.trackArtist || "Media") + (root.player?.canTogglePlaying ? (root.player.isPlaying ? "   ·   Click title to pause" : "   ·   Click title to play") : ""), "System memory", "Virtual desktops", Qt.formatDate(root.now, "dddd, d MMMM yyyy")][root.tab]
        }
        MouseArea {
            visible: root.tab === 0 && !!root.player?.canTogglePlaying
            anchors.centerIn: parent
            width: parent.width
            height: 70
            onClicked: root.player?.togglePlaying()
        }
    }
}
