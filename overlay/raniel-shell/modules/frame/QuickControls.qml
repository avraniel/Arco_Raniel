pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io
import Quickshell.Networking
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import "../core"
import "../dashboard"

Item {
    id: root
    required property int railWidth
    property bool instant: Style.reduced
    property var events: null
    Morph { id: morph; opened: root.expanded; instant: root.instant; revealMs: Style.sidebarMs; classicMs: 300 }
    property bool expanded: false
    readonly property int panelWidth: Math.min(322, parent.width - railWidth - 16)
    readonly property int radius: Math.min(Style.corner, Math.floor(width / 2))
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    property var audio: sink?.audio ?? null
    property var mic: source?.audio ?? null
    property var adapter: Bluetooth.defaultAdapter
    property var network: Networking
    readonly property bool wifiAvailable: network.backend !== NetworkBackendType.None
    readonly property bool inside: trigger.hovered || surface.hovered || volume.pressed || micSlider.pressed || brightSlider.pressed
    readonly property var player: Services.player

    property bool localDnd: false
    readonly property bool dndActive: events ? !!events.dnd : localDnd
    property string wifiSsid: ""
    property bool hasBrightness: false
    property int brightnessPercent: 100
    property var nightLight: null
    property string powerProfile: ""
    property var sinks: []
    property bool choosingOutput: false
    property string defaultSink: ""
    property string sinkLabel: ""
    property bool brightPending: false
    property int pendingBrightness: 100
    readonly property string helperScript: decodeURIComponent(Qt.resolvedUrl("quick_controls.py").toString().replace(/^file:\/\//, ""))

    readonly property bool batteryReady: UPower.displayDevice?.ready ?? false
    readonly property int batteryPercent: Math.round((UPower.displayDevice?.percentage ?? 0) * 100)
    readonly property string batteryText: !batteryReady ? ""
        : (UPower.onBattery ? "BAT " : "AC ") + (batteryPercent > 0 ? batteryPercent + "%" : "")

    x: railWidth
    y: parent.height - height - 32
    width: Math.round(panelWidth * morph.progress)
    height: panelCol.implicitHeight + 30
    Behavior on height {
        enabled: !root.instant && root.expanded
        NumberAnimation { duration: Style.duration(Style.fadeMs); easing.type: Style.switchCurve }
    }
    PwObjectTracker { objects: [root.sink, root.source].filter(Boolean) }

    function applyStatus(raw: string) {
        const trimmed = raw.trim()
        if (!trimmed) return
        try {
            const data = JSON.parse(trimmed)
            if (typeof data.ssid === "string") wifiSsid = data.ssid
            if (typeof data.brightness === "number") {
                hasBrightness = true
                if (!brightSlider.pressed && !brightProc.running && !brightPending) brightnessPercent = data.brightness
            } else {
                hasBrightness = false
            }
            nightLight = typeof data.nightLight === "boolean" ? data.nightLight : null
            powerProfile = typeof data.powerProfile === "string" ? data.powerProfile : ""
            sinks = Array.isArray(data.sinks) ? data.sinks : []
            defaultSink = data.defaultSink || ""
            if (sinks.length < 2) choosingOutput = false
            sinkLabel = typeof data.sinkLabel === "string" ? data.sinkLabel : ""
        } catch (error) {}
    }

    function refreshStatus() {
        if (probe.running || actionProc.running) return
        probe.command = ["python3", helperScript, "status"]
        probe.running = true
    }

    function runAction(args: var) {
        if (actionProc.running) return
        actionProc.command = ["python3", helperScript].concat(args)
        actionProc.running = true
    }

    function setBrightness(pct: int) {
        brightnessPercent = Math.max(5, Math.min(100, pct))
        if (brightProc.running) {
            pendingBrightness = brightnessPercent
            brightPending = true
            return
        }
        brightPending = false
        brightProc.command = ["python3", helperScript, "brightness", String(brightnessPercent)]
        brightProc.running = true
    }

    function toggleDnd() {
        if (events) events.dnd = !events.dnd
        else localDnd = !localDnd
    }

    onExpandedChanged: {
        choosingOutput = false
        if (expanded) refreshStatus()
    }
    Timer {
        interval: 5000
        repeat: true
        running: root.expanded && !root.choosingOutput
        onTriggered: root.refreshStatus()
    }
    onInsideChanged: {
        if (inside) {
            dismiss.stop()
            expanded = true
        } else dismiss.restart()
    }
    Timer { id: dismiss; interval: 230; onTriggered: root.expanded = false }

    Timer { id: failure; interval: 2600 }
    Process {
        id: probe
        stdout: StdioCollector { onStreamFinished: if (!actionProc.running) root.applyStatus(text) }
    }
    Process {
        id: actionProc
        onExited: code => { if (code !== 0) failure.restart() }
        stdout: StdioCollector { onStreamFinished: root.applyStatus(text) }
    }
    Process {
        id: brightProc
        onExited: if (root.brightPending) root.setBrightness(root.pendingBrightness)
    }
    Process {
        id: launcherProc
    }

    Item {
        x: -root.railWidth
        y: root.height - 98
        width: root.railWidth
        height: 118
        HoverHandler { id: trigger }
        Rectangle {
            anchors.fill: parent
            anchors.margins: 5
            radius: Style.radius
            color: Style.accentGlow
            visible: root.expanded
        }
    }
    HoverHandler { id: surface }

    EdgeSurface { anchors.fill: parent; radius: root.radius }
    Item {
        anchors.fill: parent
        clip: true
        visible: root.width > 0
        opacity: morph.opacity
        enabled: root.expanded

        Column {
            id: panelCol
            visible: !root.choosingOutput
            anchors.right: parent.right
            anchors.rightMargin: 16
            y: 16
            width: root.panelWidth - 32
            spacing: 8

            // Header + Battery details (height 20; Vol row starts at y: 44 to preserve smoke coords)
            Item {
                width: parent.width
                height: 20
                Text {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: failure.running ? "Action failed" : "Quick controls"
                    color: Style.text
                    font { family: Style.fontFamily; pixelSize: Style.heading; bold: true }
                }
                Rectangle {
                    visible: root.batteryText.length > 0
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    width: batLabel.implicitWidth + 14
                    height: 20
                    radius: 10
                    color: Style.card
                    border.width: 1
                    border.color: Style.edgeLine
                    Text {
                        id: batLabel
                        anchors.centerIn: parent
                        text: root.batteryText
                        color: UPower.onBattery && root.batteryPercent <= 20 ? Style.accent : Style.muted
                        font { family: Style.fontFamily; pixelSize: 10; bold: true }
                    }
                }
            }

            // Output Volume row (y: 44..98)
            Row {
                width: parent.width
                spacing: 12
                Tile {
                    width: 82
                    height: 54
                    label: root.audio?.muted ? "Unmute" : "Mute"
                    status: root.audio ? Math.round(root.audio.volume * 100) + "%" : "Unavailable"
                    enabled: !!root.audio
                    active: !!root.audio?.muted
                    onChosen: if (root.audio) root.audio.muted = !root.audio.muted
                }
                Slider {
                    id: volume
                    width: parent.width - 94
                    height: 54
                    enabled: !!root.audio
                    value: Math.min(1, root.audio?.volume ?? 0)
                    onMoved: if (root.audio) root.audio.volume = value
                    background: Rectangle {
                        x: volume.leftPadding; y: (volume.height - height) / 2
                        width: volume.availableWidth; height: 6; radius: 3; color: Style.raised
                        Rectangle { width: volume.visualPosition * parent.width; height: 6; radius: 3; color: Style.accent }
                    }
                    handle: Rectangle {
                        x: volume.leftPadding + volume.visualPosition * (volume.availableWidth - width)
                        y: (volume.height - height) / 2
                        scale: volume.pressed ? 1.24 : 1
                        Behavior on scale { NumberAnimation { duration: Style.duration(Style.microMs) } }
                        width: 16; height: 16; radius: 8; color: volume.enabled ? Style.text : Style.muted
                    }
                }
            }

            Item { width: 1; height: 2 }

            // Wi-Fi + Bluetooth row (y: 108..174)
            Row {
                width: parent.width
                spacing: Style.gap
                Tile {
                    label: "Wi-Fi"
                    status: !enabled ? "Unavailable"
                        : !active ? "Off"
                        : (root.wifiSsid || "On")
                    enabled: root.wifiAvailable
                    active: root.network.wifiEnabled
                    onChosen: root.network.wifiEnabled = !root.network.wifiEnabled
                }
                Tile {
                    label: "Bluetooth"
                    enabled: !!root.adapter
                    active: !!root.adapter?.enabled
                    onChosen: if (root.adapter) root.adapter.enabled = !root.adapter.enabled
                }
            }

            // DND + Night Light + Audio Output switcher
            Row {
                width: parent.width
                spacing: 6
                Chip {
                    width: (parent.width - 12) / 3
                    label: root.dndActive ? "DND On" : "DND"
                    active: root.dndActive
                    onChosen: root.toggleDnd()
                }
                Chip {
                    width: (parent.width - 12) / 3
                    label: "Night"
                    enabled: root.nightLight !== null
                    active: root.nightLight === true
                    onChosen: root.runAction(["night-toggle"])
                }
                Chip {
                    width: (parent.width - 12) / 3
                    label: root.sinks.length > 1 ? (root.sinkLabel || "Output") : (root.sinkLabel || "Audio")
                    enabled: root.sinks.length > 1 && !actionProc.running
                    active: false
                    onChosen: root.choosingOutput = true
                }
            }

            // Mic mute + input slider
            Row {
                width: parent.width
                height: 30
                spacing: 8
                Chip {
                    width: 66
                    height: 30
                    label: root.mic?.muted ? "Mic Off" : "Mic"
                    enabled: !!root.mic
                    active: !!root.mic?.muted
                    onChosen: if (root.mic) root.mic.muted = !root.mic.muted
                }
                Slider {
                    id: micSlider
                    width: parent.width - 74
                    height: 30
                    enabled: !!root.mic
                    value: Math.min(1, root.mic?.volume ?? 0)
                    onMoved: if (root.mic) root.mic.volume = value
                    background: Rectangle {
                        x: micSlider.leftPadding; y: (micSlider.height - height) / 2
                        width: micSlider.availableWidth; height: 5; radius: 2.5; color: Style.raised
                        Rectangle { width: micSlider.visualPosition * parent.width; height: 5; radius: 2.5; color: root.mic?.muted ? Style.muted : Style.cool }
                    }
                    handle: Rectangle {
                        x: micSlider.leftPadding + micSlider.visualPosition * (micSlider.availableWidth - width)
                        y: (micSlider.height - height) / 2
                        scale: micSlider.pressed ? 1.2 : 1
                        width: 13; height: 13; radius: 6.5; color: micSlider.enabled ? Style.text : Style.muted
                    }
                }
            }

            // Brightness slider (auto-hidden when no backlight device exists)
            Row {
                visible: root.hasBrightness
                width: parent.width
                height: 30
                spacing: 8
                Text {
                    width: 66
                    height: 30
                    verticalAlignment: Text.AlignVCenter
                    horizontalAlignment: Text.AlignHCenter
                    text: "☀ " + root.brightnessPercent + "%"
                    color: Style.muted
                    font { family: Style.fontFamily; pixelSize: 11; bold: true }
                }
                Slider {
                    id: brightSlider
                    width: parent.width - 74
                    height: 30
                    from: 5
                    to: 100
                    value: root.brightnessPercent
                    onMoved: root.setBrightness(Math.round(value))
                    background: Rectangle {
                        x: brightSlider.leftPadding; y: (brightSlider.height - height) / 2
                        width: brightSlider.availableWidth; height: 5; radius: 2.5; color: Style.raised
                        Rectangle { width: brightSlider.visualPosition * parent.width; height: 5; radius: 2.5; color: Style.warm }
                    }
                    handle: Rectangle {
                        x: brightSlider.leftPadding + brightSlider.visualPosition * (brightSlider.availableWidth - width)
                        y: (brightSlider.height - height) / 2
                        scale: brightSlider.pressed ? 1.2 : 1
                        width: 13; height: 13; radius: 6.5; color: Style.text
                    }
                }
            }

            // Power profile selector (auto-hidden when daemon is unavailable)
            Row {
                visible: root.powerProfile.length > 0
                width: parent.width
                height: 28
                spacing: 4
                Repeater {
                    model: [
                        { id: "power-saver", label: "Saver" },
                        { id: "balanced", label: "Balanced" },
                        { id: "performance", label: "Perf" }
                    ]
                    Chip {
                        required property var modelData
                        width: (parent.width - 8) / 3
                        height: 28
                        label: modelData.label
                        active: root.powerProfile === modelData.id
                        onChosen: root.runAction(["profile", modelData.id])
                    }
                }
            }

            // Mini Now Playing strip
            Rectangle {
                visible: !!root.player
                width: parent.width
                height: 46
                radius: 13
                color: Style.card
                border.width: 1
                border.color: Style.edgeLine
                Row {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 8
                    spacing: 8
                    Column {
                        width: parent.width - 70
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 1
                        Text {
                            width: parent.width
                            elide: Text.ElideRight
                            textFormat: Text.PlainText
                            text: root.player?.trackTitle || (root.player?.isPlaying ? "Now playing" : "Media ready")
                            color: Style.text
                            font { family: Style.fontFamily; pixelSize: 12; bold: true }
                        }
                        Text {
                            width: parent.width
                            elide: Text.ElideRight
                            textFormat: Text.PlainText
                            text: root.player?.trackArtist || root.player?.identity || ""
                            color: Style.muted
                            font { family: Style.fontFamily; pixelSize: 10 }
                        }
                    }
                    Rectangle {
                        width: 28; height: 28; radius: 14
                        anchors.verticalCenter: parent.verticalCenter
                        enabled: !!root.player?.canTogglePlaying
                        color: playHit.containsMouse ? Style.raised : Style.selected
                        Text {
                            anchors.centerIn: parent
                            text: root.player?.isPlaying ? "Ⅱ" : "▶"
                            color: Style.accent
                            font { family: Style.fontFamily; pixelSize: 11; bold: true }
                        }
                        MouseArea {
                            id: playHit
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.player?.togglePlaying()
                        }
                    }
                    Rectangle {
                        width: 26; height: 26; radius: 13
                        anchors.verticalCenter: parent.verticalCenter
                        enabled: !!root.player?.canGoNext
                        opacity: enabled ? 1 : 0.4
                        color: nextHit.containsMouse ? Style.raised : "transparent"
                        Text {
                            anchors.centerIn: parent
                            text: "▶|"
                            color: Style.text
                            font { family: Style.fontFamily; pixelSize: 10; bold: true }
                        }
                        MouseArea {
                            id: nextHit
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.player?.next()
                        }
                    }
                }
            }

            // Quick Actions: Screenshot, Color Picker, Lock
            Row {
                width: parent.width
                spacing: 6
                Chip {
                    width: (parent.width - 12) / 3
                    height: 30
                    label: "Shot"
                    active: false
                    onChosen: {
                        root.expanded = false
                        launcherProc.command = ["python3", root.helperScript, "screenshot"]
                        launcherProc.running = true
                    }
                }
                Chip {
                    width: (parent.width - 12) / 3
                    height: 30
                    label: "Pick"
                    active: false
                    onChosen: {
                        root.expanded = false
                        launcherProc.command = ["python3", root.helperScript, "color-picker"]
                        launcherProc.running = true
                    }
                }
                Chip {
                    width: (parent.width - 12) / 3
                    height: 30
                    label: "Lock"
                    active: false
                    onChosen: {
                        root.expanded = false
                        launcherProc.command = ["python3", root.helperScript, "lock"]
                        launcherProc.running = true
                    }
                }
            }
        }

        Column {
            visible: root.choosingOutput
            anchors.right: parent.right
            anchors.rightMargin: 16
            y: 16
            width: root.panelWidth - 32
            spacing: 8
            Chip {
                width: parent.width
                label: "‹  Back to Quick controls"
                active: false
                onChosen: root.choosingOutput = false
            }
            Text {
                text: "Audio output"
                color: Style.text
                font { family: Style.fontFamily; pixelSize: Style.heading; bold: true }
            }
            ListView {
                width: parent.width
                height: Math.max(0, root.height - y - 16)
                clip: true
                spacing: 6
                model: root.sinks
                ScrollBar.vertical: ScrollBar {}
                delegate: Chip {
                    required property var modelData
                    width: ListView.view.width
                    active: modelData.name === root.defaultSink
                    label: (active ? "✓  " : "") + modelData.label
                    onChosen: {
                        root.choosingOutput = false
                        if (!active) root.runAction(["sink", modelData.name])
                    }
                }
            }
        }
    }

    component Tile: Rectangle {
        id: tile
        required property string label
        required property bool active
        property string status: !enabled ? "Unavailable" : active ? "On" : "Off"
        signal chosen()
        width: (parent.width - 10) / 2
        height: 66
        radius: 15
        Behavior on color { ColorAnimation { duration: Style.duration(Style.microMs) } }
        color: active ? Style.selected : Style.card
        border.width: 1
        border.color: click.containsMouse ? Style.accent : Style.edgeLine
        opacity: enabled ? 1 : 0.6
        Column {
            anchors.centerIn: parent
            width: parent.width - 12
            spacing: 3
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: tile.label
                color: Style.text
                font { family: Style.fontFamily; bold: true }
            }
            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                textFormat: Text.PlainText
                text: tile.status
                color: Style.muted
                font { family: Style.fontFamily; pixelSize: 11 }
            }
        }
        MouseArea {
            id: click
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: tile.chosen()
        }
    }

    component Chip: Rectangle {
        id: chip
        required property string label
        required property bool active
        signal chosen()
        height: 34
        radius: 11
        color: active ? Style.accent : (chipClick.containsMouse ? Style.raised : Style.card)
        border.width: 1
        border.color: active ? Style.accent : (chipClick.containsMouse ? Style.accent : Style.edgeLine)
        opacity: enabled ? 1 : 0.45
        Behavior on color { ColorAnimation { duration: Style.duration(Style.microMs) } }
        Text {
            anchors.centerIn: parent
            width: parent.width - 8
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            textFormat: Text.PlainText
            text: chip.label
            color: chip.active ? Style.ink : Style.text
            font { family: Style.fontFamily; pixelSize: 11; bold: true }
        }
        MouseArea {
            id: chipClick
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: chip.chosen()
        }
    }
}
