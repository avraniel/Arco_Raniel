pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes
import "../core"
import "."

Item {
    id: root
    property bool expanded: false
    property int tab: 0
    readonly property int pageIndex: tab
    
    property bool reducedMotion: Style.reduced
    Morph { id: morph; opened: root.expanded; revealMs: Style.expandMs; instant: root.reducedMotion }
    readonly property real progress: morph.progress
    readonly property real t: morph.progress
    readonly property int corner: Math.min(Style.corner, Math.floor((height - Style.border) / 2))
    readonly property real edge: x
    property date now: new Date()
    readonly property var player: Services.player
    readonly property var metrics: Services.metrics
    property var cpuHistory: []
    property var gpuHistory: []
    property var ramHistory: []
    property var downHistory: []
    property var upHistory: []
    property bool weatherEnabled: true
    required property var workspaces
    property var productivity: null
    property string shortcutStatus: "Starting…"
    property string shortcutDetail: ""

    readonly property int pageHeight: Math.min([472, 332, 324, 420, 592][tab], parent.height - 16)
    property real bodyHeight: pageHeight
    Behavior on bodyHeight {
        enabled: !root.reducedMotion
        NumberAnimation { duration: Style.duration(280); easing.type: Style.switchCurve }
    }
    readonly property int openWidth: Math.round(Math.min(parent.width - 80, Math.max(640, Math.min(900, parent.width * 0.46))))
    readonly property int triggerWidth: Style.classic ? openWidth : Math.min(openWidth, 288)
    width: Math.round(triggerWidth + (openWidth - triggerWidth) * t)
    height: Style.border + Math.round((bodyHeight - Style.border) * t)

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
        onTriggered: if (!hubPrefs.dialogOpen) root.expanded = false
    }

    // One contour spans the output. The top closure sits outside the surface.
    Shape {
        x: -root.edge
        width: root.parent.width
        height: root.parent.height
        ShapePath {
            fillColor: Style.surface
            strokeWidth: -1
            startX: 0
            startY: Style.border + Style.corner
            PathQuad { controlX: 0; controlY: Style.border; x: Style.corner; y: Style.border }
            PathLine { x: root.edge - 20 * root.t; y: Style.border }
            PathQuad { controlX: root.edge; controlY: Style.border; x: root.edge; y: Style.border + 13 * root.t }
            PathLine { x: root.edge; y: root.height - root.corner }
            PathArc { x: root.edge + root.corner; y: root.height; radiusX: root.corner; radiusY: root.corner; direction: PathArc.Counterclockwise }
            PathLine { x: root.edge + root.width - root.corner; y: root.height }
            PathArc { x: root.edge + root.width; y: root.height - root.corner; radiusX: root.corner; radiusY: root.corner; direction: PathArc.Counterclockwise }
            PathLine { x: root.edge + root.width; y: Style.border + 13 * root.t }
            PathQuad { controlX: root.edge + root.width; controlY: Style.border; x: root.edge + root.width + 20 * root.t; y: Style.border }
            PathLine { x: root.parent.width - Style.border - Style.corner; y: Style.border }
            PathQuad { controlX: root.parent.width - Style.border; controlY: Style.border; x: root.parent.width - Style.border; y: Style.border + Style.corner }
            PathLine { x: root.parent.width - Style.border; y: root.parent.height - Style.border - Style.corner }
            PathQuad { controlX: root.parent.width - Style.border; controlY: root.parent.height - Style.border; x: root.parent.width - Style.border - Style.corner; y: root.parent.height - Style.border }
            PathLine { x: Style.corner; y: root.parent.height - Style.border }
            PathQuad { controlX: 0; controlY: root.parent.height - Style.border; x: 0; y: root.parent.height - Style.border - Style.corner }
            // Open both outlines at the rail. Fill closes them without stroking the seam.
            PathMove { x: 0; y: root.parent.height + 2 }
            PathLine { x: root.parent.width + 1; y: root.parent.height + 2 }
            PathLine { x: root.parent.width + 1; y: -2 }
            PathLine { x: 0; y: -2 }
        }
    }

    Timer {
        running: root.expanded && (root.tab === 0 || root.tab === 3)
        triggeredOnStart: true
        repeat: true
        interval: 15000
        onTriggered: root.now = new Date()
    }
    Demand {
        owner: Services
        service: "metricUsers"
        active: root.expanded && (root.tab === 0 || root.tab === 2)
    }
    Timer {
        running: root.expanded && root.tab === 2
        repeat: true; interval: 1700
        onTriggered: {
            root.cpuHistory = root.cpuHistory.concat([root.metrics.cpu ?? 0]).slice(-48)
            root.gpuHistory = root.gpuHistory.concat([root.metrics.gpu ?? 0]).slice(-48)
            root.ramHistory = root.ramHistory.concat([root.metrics.ram ?? 0]).slice(-48)
            root.downHistory = root.downHistory.concat([root.metrics.down ?? 0]).slice(-48)
            root.upHistory = root.upHistory.concat([root.metrics.up ?? 0]).slice(-48)
        }
    }
    MouseArea {
        anchors.fill: parent
        onClicked: root.expanded = !root.expanded
    }
    Item {
        anchors.fill: parent
        anchors.leftMargin: Style.padding
        anchors.rightMargin: Style.padding
        anchors.bottomMargin: 14
        clip: true
        visible: root.height > 24
        enabled: root.expanded
        opacity: morph.opacity
        Item {
            width: root.openWidth - 2 * Style.padding
            anchors.horizontalCenter: parent.horizontalCenter
            height: root.bodyHeight - 14
            anchors.bottom: parent.bottom
            Row {
                width: parent.width
                height: 74
                Repeater {
                    model: ["Dashboard", "Media", "Performance", "Weather", "Settings"]
                    Rectangle {
                        id: button
                        required property int index
                        required property string modelData
                        readonly property int page: index
                        width: parent.width / 5
                        height: 68
                        radius: 14
                        color: hit.containsMouse ? Style.card : "transparent"
                        Text {
                            font.family: Style.fontFamily
                            anchors.centerIn: parent
                            horizontalAlignment: Text.AlignHCenter
                            width: parent.width - 4
                            fontSizeMode: Text.HorizontalFit; minimumPixelSize: 10
                            text: ["◫", "♫", "◴", "☼", "⚙"][button.index] + "\n" + button.modelData
                            color: root.tab === button.page ? Style.accent : Style.muted
                            font.pixelSize: Style.body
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
                width: parent.width / 5
                x: root.pageIndex * width
                height: 3
                radius: 2
                color: Style.accent
                Behavior on x {
                    enabled: !root.reducedMotion
                    NumberAnimation { duration: Style.duration(240); easing.type: Easing.OutCubic }
                }
            }
            Item {
                id: page
                y: 82
                width: parent.width
                height: parent.height - y
                clip: true
                // Keep all pages mounted so rapid reversals start at the current position.
                Item {
                    id: strip
                    readonly property real pageOffset: -x / Math.max(1, page.width)
                    function fade(index: int): real {
                        return Style.classic ? 1 : Math.max(0, 1 - Math.abs(pageOffset - index) * 0.8)
                    }
                    width: page.width * 5
                    height: page.height
                    x: -root.pageIndex * page.width
                    Behavior on x {
                        enabled: !root.reducedMotion && root.expanded
                        NumberAnimation { duration: Style.duration(300); easing.type: Style.switchCurve }
                    }
                    DashboardOverview {
                        opacity: strip.fade(0)
                        width: page.width; height: page.height
                        now: root.now; metrics: root.metrics; player: root.player
                        reducedMotion: root.reducedMotion
                        active: root.expanded && root.tab === 0
                        workspaces: root.workspaces
                        onMediaRequested: root.tab = 1
                    }
                    Player {
                        opacity: strip.fade(1)
                        x: page.width
                        width: page.width
                        height: page.height
                        player: root.player
                        instant: root.reducedMotion
                        active: root.tab === 1 && root.expanded
                    }
                    Column {
                        clip: true
                        visible: strip.x < -page.width && strip.x > -3 * page.width
                        opacity: strip.fade(2)
                        x: page.width * 2
                        width: page.width
                        height: page.height
                        spacing: 10
                        Row {
                            width: parent.width; height: parent.height - 56; spacing: 10
                            PerfCard {
                                width: (parent.width - 20) / 3; height: parent.height
                                title: "CPU"; subtitle: root.metrics.cpu_name || "Processor"
                                value: root.metrics.cpu; accent: Style.accent
                                stat1: "Temp"; value1: root.metrics.temp == null ? "—" : root.metrics.temp + "°C"
                                stat2: "Cores"; value2: "CPU"; history: root.cpuHistory
                            }
                            PerfCard {
                                width: (parent.width - 20) / 3; height: parent.height
                                title: "GPU"; subtitle: root.metrics.gpu_name || "Graphics adapter"
                                value: root.metrics.gpu; accent: Style.warm
                                stat1: "Load"; value1: root.metrics.gpu == null ? "Unavailable" : root.metrics.gpu + "%"
                                stat2: "Temperature"; value2: "Sensor dependent"; history: root.gpuHistory
                            }
                            PerfCard {
                                width: (parent.width - 20) / 3; height: parent.height
                                title: "RAM"; subtitle: (root.metrics.total_gib ?? "—") + " GiB total"
                                value: root.metrics.ram; accent: Style.cool
                                stat1: "In use"; value1: (root.metrics.gib ?? "—") + " GiB"
                                stat2: "Free"; value2: (root.metrics.free_gib ?? "—") + " GiB"; history: root.ramHistory
                            }
                        }
                        Rectangle {
                            width: parent.width; height: 46; radius: Style.radius; color: Style.card
                            Row {
                                anchors.fill: parent; anchors.margins: 10; spacing: 12
                                Text { text: "↓  " + (root.metrics.down ?? 0) + " B/s"; color: Style.text; font.pixelSize: Style.small; anchors.verticalCenter: parent.verticalCenter }
                                Canvas {
                                    id: downHistoryGraph
                                    width: parent.width * 0.34; height: 24; anchors.verticalCenter: parent.verticalCenter
                                    onPaint: draw(getContext("2d"), root.downHistory, Style.accent)
                                    function draw(ctx, values, tint) {
                                        ctx.clearRect(0,0,width,height); if (!values.length) return
                                        ctx.beginPath(); values.forEach((v,i)=>{const x=i*width/Math.max(1,values.length-1),y=height-2-Math.min(1,v/1000000)*(height-4);if(i===0)ctx.moveTo(x,y);else ctx.lineTo(x,y)})
                                        ctx.strokeStyle=tint;ctx.lineWidth=2;ctx.stroke()
                                    }
                                    Connections { target: root; function onDownHistoryChanged() { downHistoryGraph.requestPaint() } }
                                }
                                Text { text: "↑  " + (root.metrics.up ?? 0) + " B/s"; color: Style.text; font.pixelSize: Style.small; anchors.verticalCenter: parent.verticalCenter }
                                Canvas {
                                    id: upHistoryGraph
                                    width: parent.width * 0.34; height: 24; anchors.verticalCenter: parent.verticalCenter
                                    onPaint: draw(getContext("2d"), root.upHistory, Style.warm)
                                    function draw(ctx, values, tint) {
                                        ctx.clearRect(0,0,width,height); if (!values.length) return
                                        ctx.beginPath(); values.forEach((v,i)=>{const x=i*width/Math.max(1,values.length-1),y=height-2-Math.min(1,v/1000000)*(height-4);if(i===0)ctx.moveTo(x,y);else ctx.lineTo(x,y)})
                                        ctx.strokeStyle=tint;ctx.lineWidth=2;ctx.stroke()
                                    }
                                    Connections { target: root; function onUpHistoryChanged() { upHistoryGraph.requestPaint() } }
                                }
                            }
                        }
                    }
                    WeatherForecast {
                        x: page.width * 3
                        width: page.width
                        height: page.height
                        active: root.weatherEnabled && root.expanded && root.tab === 3
                    }
                    Preferences {
                        id: hubPrefs
                        x: page.width * 4
                        width: page.width
                        height: page.height
                        opacity: strip.fade(4)
                        visible: strip.x < -page.width * 3
                        enabled: root.tab === 4
                        productivity: root.productivity
                        shortcutStatus: root.shortcutStatus
                        shortcutDetail: root.shortcutDetail
                    }
                }
            }
        }
    }
}
