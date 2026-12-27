pragma ComponentBehavior: Bound
import QtQuick
import Quickshell.Io
import "../core"

Rectangle {
    id: badge
    signal showTip(string label)
    signal hideTip()
    property var usage: ({})
    property bool expanded: false
    onVisibleChanged: if (!visible) expanded = false
    onExpandedChanged: {
        if (expanded) {
            hideTip()
            reader.running = true
        } else if (hit.containsMouse) showTip(tip)
    }
    Timer { id: dismiss; interval: 6000; onTriggered: badge.expanded = false }
    width: 36
    height: 44
    radius: 13
    color: expanded || hit.containsMouse ? Style.raised : Style.card
    border.color: expanded || hit.containsMouse ? Style.accent : Style.edgeLine

    function detail(window) {
        if (!window) return "—"
        const minutes = window.minutes
        const name = minutes === 10080 ? "7d" : minutes % 60 === 0 ? minutes / 60 + "h" : minutes + "m"
        return name + " " + Math.floor(window.left) + "%"
    }
    readonly property string tip: !usage.primary && !usage.secondary ? "Codex · No recent quota data"
        : "Codex left " + detail(usage.primary) + " · " + detail(usage.secondary)
    onTipChanged: if (!expanded && hit.containsMouse) showTip(tip)
    Process {
        id: reader
        command: ["python3", "-B", decodeURIComponent(Qt.resolvedUrl("codex_usage.py").toString().replace(/^file:\/\//, ""))]
        stdout: SplitParser {
            onRead: line => {
                try { badge.usage = JSON.parse(line) }
                catch (error) { badge.usage = {} }
            }
        }
        onExited: code => { if (code !== 0) badge.usage = {} }
    }
    Timer {
        running: badge.visible
        interval: badge.expanded ? 5000 : 15000
        triggeredOnStart: true
        repeat: true
        onTriggered: reader.running = true
    }
    Column {
        anchors.centerIn: parent
        spacing: 3
        CodexIcon { anchors.horizontalCenter: parent.horizontalCenter }
        Repeater {
            model: ["primary", "secondary"]
            delegate: Rectangle {
                id: track
                required property string modelData
                readonly property var quota: badge.usage[modelData]
                width: 24
                height: 3
                radius: 1.5
                color: Style.edgeLine
                Rectangle {
                    width: parent.width * (track.quota?.left ?? 0) / 100
                    height: parent.height
                    radius: parent.radius
                    color: (track.quota?.left ?? 0) <= 10 ? "#ffb454"
                        : track.modelData === "primary" ? Style.accent : Style.text
                    Behavior on width { NumberAnimation { duration: Style.duration(Style.microMs) } }
                }
            }
        }
    }
    MouseArea {
        id: hit
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onEntered: {
            if (!reader.running) reader.running = true
            dismiss.stop()
            if (!badge.expanded) badge.showTip(badge.tip)
        }
        onExited: {
            if (badge.expanded) dismiss.restart()
            else badge.hideTip()
        }
        onClicked: badge.expanded = !badge.expanded
    }
}
