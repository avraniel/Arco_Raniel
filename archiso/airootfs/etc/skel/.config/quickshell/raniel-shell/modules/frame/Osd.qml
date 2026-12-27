pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import "../core"

Item {
    id: root
    property bool instant: Style.reduced
    property bool shown: false
    property bool armed: false
    property string kind: "volume"
    property string label: "Volume"
    property int percent: 0
    property bool muted: false
    property int lastVolume: -1
    property bool lastMuted: false
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var audio: sink?.audio ?? null
    readonly property string iconName: kind === "brightness"
        ? "display-brightness"
        : (muted || percent === 0 ? "audio-volume-muted" : percent < 35 ? "audio-volume-low" : percent < 70 ? "audio-volume-medium" : "audio-volume-high")
    readonly property string fallbackGlyph: kind === "brightness" ? "☀" : (muted || percent === 0 ? "✕" : "♪")

    width: 248
    height: 54
    anchors.horizontalCenter: parent ? parent.horizontalCenter : undefined
    y: parent ? parent.height - height - (shown ? 78 : 66) : 0
    opacity: shown ? 1 : 0
    visible: opacity > 0.01
    Behavior on opacity { enabled: !root.instant; NumberAnimation { duration: Style.duration(Style.fadeMs); easing.type: Easing.OutCubic } }
    Behavior on y { enabled: !root.instant; NumberAnimation { duration: Style.duration(Style.microMs); easing.type: Easing.OutCubic } }

    PwObjectTracker { objects: root.sink ? [root.sink] : [] }

    function show(nextKind: string, nextLabel: string, nextPercent: int, isMuted: bool) {
        kind = nextKind
        label = nextLabel
        percent = Math.max(0, Math.min(100, nextPercent))
        muted = isMuted
        shown = true
        hideTimer.restart()
    }

    function syncAudio(notify: bool) {
        if (!audio) return
        const vol = Math.max(0, Math.min(100, Math.round(audio.volume * 100)))
        const isMuted = !!audio.muted
        if (!notify || !armed) {
            lastVolume = vol
            lastMuted = isMuted
            return
        }
        if (vol !== lastVolume || isMuted !== lastMuted) {
            lastVolume = vol
            lastMuted = isMuted
            show("volume", isMuted ? "Muted" : "Volume", isMuted ? 0 : vol, isMuted)
        }
    }

    onAudioChanged: syncAudio(false)
    Timer {
        interval: 600
        running: true
        onTriggered: {
            root.syncAudio(false)
            root.armed = true
        }
    }
    Timer {
        id: hideTimer
        interval: 1600
        onTriggered: root.shown = false
    }
    Connections {
        target: root.audio
        function onVolumeChanged() { root.syncAudio(true) }
        function onMutedChanged() { root.syncAudio(true) }
    }
    Process {
        running: true
        command: ["python3", decodeURIComponent(Qt.resolvedUrl("brightness_watch.py").toString().replace(/^file:\/\//, ""))]
        stdout: SplitParser {
            onRead: line => {
                try {
                    const data = JSON.parse(line)
                    if (data.kind === "brightness" && typeof data.percent === "number")
                        root.show("brightness", "Brightness", data.percent, false)
                } catch (error) {}
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: Style.surface
        border.width: 1
        border.color: root.muted ? Style.edgeLine : Qt.rgba(Style.accent.r, Style.accent.g, Style.accent.b, 0.35)

        Row {
            anchors.fill: parent
            anchors.leftMargin: 16
            anchors.rightMargin: 18
            spacing: 12

            Rectangle {
                width: 30; height: 30; radius: 15
                anchors.verticalCenter: parent.verticalCenter
                color: root.muted ? Style.raised : Style.selected
                Image {
                    id: icon
                    anchors.centerIn: parent
                    width: 18; height: 18
                    sourceSize: Qt.size(36, 36)
                    visible: status === Image.Ready
                    source: Quickshell.iconPath(root.iconName, "")
                }
                Text {
                    anchors.centerIn: parent
                    visible: !icon.visible
                    text: root.fallbackGlyph
                    color: root.muted ? Style.muted : Style.accent
                    font { family: Style.fontFamily; pixelSize: 13; bold: true }
                }
            }

            Column {
                width: parent.width - 42
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6
                Row {
                    width: parent.width
                    Text {
                        width: parent.width - pctText.implicitWidth
                        text: root.label
                        color: Style.text
                        font { family: Style.fontFamily; pixelSize: Style.small; bold: true }
                        elide: Text.ElideRight
                    }
                    Text {
                        id: pctText
                        text: root.muted ? "Off" : root.percent + "%"
                        color: root.muted ? Style.muted : Style.accent
                        font { family: Style.fontFamily; pixelSize: Style.small; bold: true }
                    }
                }
                Rectangle {
                    width: parent.width
                    height: 6
                    radius: 3
                    color: Style.raised
                    clip: true
                    Rectangle {
                        height: parent.height
                        width: parent.width * (root.percent / 100)
                        radius: 3
                        color: root.muted ? Style.muted : Style.accent
                        Behavior on width {
                            enabled: !root.instant
                            NumberAnimation { duration: Style.duration(90); easing.type: Easing.OutCubic }
                        }
                    }
                }
            }
        }
    }
}
