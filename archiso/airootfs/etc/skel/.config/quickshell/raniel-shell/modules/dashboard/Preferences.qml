pragma ComponentBehavior: Bound
import QtQuick
import "../core"
import "../productivity"

Flickable {
    id: prefs
    objectName: "appearanceScroll"
    clip: true
    contentWidth: width
    contentHeight: layout.height
    boundsBehavior: Flickable.StopAtBounds
    readonly property bool narrow: width < 565
    property var productivity: null
    readonly property bool dialogOpen: (hubSettings.item as HubSettings)?.dialogOpen ?? false
    property string shortcutStatus: "Starting…"
    property string shortcutDetail: ""

    Column {
        id: layout
        width: prefs.width
        spacing: 10
        Row {
            width: parent.width; height: 30
            spacing: 8
            Rectangle {
                width: 14; height: 14; radius: 7; y: 8
                color: Style.accent
            }
            Text {
                width: parent.width - 116; height: parent.height
                verticalAlignment: Text.AlignVCenter
                font { family: Style.fontFamily; pixelSize: Style.small }
                elide: Text.ElideRight
                text: "Ctrl+Meta+Space  ·  " + prefs.shortcutStatus + "  ·  "
                    + (!Style.dynamicAccent ? "Appearance changes save automatically"
                    : Style.sampling ? "Sampling wallpaper accent…"
                    : Style.wallpaperColor ? "Wallpaper accent  ·  " + Style.wallpaperColor
                    : "No wallpaper accent available")
                color: prefs.shortcutStatus === "Ready" ? Style.muted : Style.accent
            }
            Rectangle {
                objectName: "resetAppearance"
                width: 86; height: 30; radius: 12
                color: reset.containsMouse ? Style.raised : Style.card
                Text { anchors.centerIn: parent; text: "Reset"; color: Style.accent; font { family: Style.fontFamily; bold: true } }
                MouseArea {
                    id: reset
                    anchors.fill: parent; hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Style.reset()
                }
            }
        }
        Text {
            width: parent.width - 20
            visible: prefs.shortcutDetail.length > 0
            text: "Shortcut detail: " + prefs.shortcutDetail
            wrapMode: Text.Wrap
            color: Style.muted
            font { family: Style.fontFamily; pixelSize: Style.small }
        }
        Grid {
            columns: prefs.narrow ? 1 : 2
            spacing: Style.gap
            Repeater {
                model: [
                    { key: "palette", title: "Theme", labels: ["Cyberpunk Red", "Minimal Black", "Glass", "Snow White"] },
                    { key: "preset", title: "Motion", labels: ["Classic", "Fluid", "Elastic", "Minimal"] },
                    { key: "speed", title: "Animation speed", labels: ["0.75×", "1×", "1.25×", "1.5×"], values: [75,100,125,150] },
                    { key: "reduce", title: "Reduced motion", labels: ["Off", "On"], values: [false,true] },
                    { key: "thickness", title: "Frame thickness", labels: ["4 px","8 px","12 px"], values: [4,8,12] },
                    { key: "rounding", title: "Corner radius", labels: ["12 px","22 px","30 px"], values: [12,22,30] },
                    { key: "rail", title: "Sidebar width", labels: ["44 px","52 px","64 px"], values: [44,52,64] },
                    { key: "label", title: "Desktop label", labels: ["Hide","Show"], values: [false,true] },
                    { key: "timeoutMs", title: "Notification preview", labels: ["3 s","4.5 s","7 s","10 s"], values: [3000,4500,7000,10000] },
                    { key: "dynamic", title: "Wallpaper accent", labels: ["Off","On"], values: [false,true] },
                    { key: "followLock", title: "Lock screen wallpaper", labels: ["Off","Follow desktop"], values: [false,true] },
                    { key: "stillLock", title: "Video wallpaper", labels: ["Live (muted)","Still frame"], values: [false,true] },
                    { key: "intensity", title: "Tint intensity", labels: ["Subtle","Balanced","Vivid"], values: [0,1,2] }
                ]
                Rectangle {
                    id: group
                    required property var modelData
                    readonly property var current: ({
                        palette: Style.theme, preset: Style.motion, speed: Style.speed,
                        reduce: Style.reduced, thickness: Style.border, rounding: Style.corner,
                        rail: Style.railWidth, label: Style.showLabel, timeoutMs: Style.previewMs,
                        stillLock: Style.stillLock, followLock: Style.followLock, dynamic: Style.dynamicAccent, intensity: Style.accentIntensity
                    })[modelData.key]
                    width: prefs.narrow ? prefs.width : Math.floor((prefs.width - Style.gap) / 2)
                    height: 70; radius: Math.min(Style.radius, 16)
                    color: Style.card
                    Text {
                        x: 13; y: 8
                        text: group.modelData.key === "followLock" && Style.followLock && Style.lockStatus
                            ? "Lock screen · " + Style.lockStatus : group.modelData.title; color: Style.muted
                        font { family: Style.fontFamily; pixelSize: Style.small; bold: true }
                    }
                    Row {
                        x: 6; y: 29
                        width: parent.width - 12
                        Repeater {
                            model: group.modelData.labels
                            Rectangle {
                                id: option
                                required property int index
                                required property string modelData
                                readonly property var value: group.modelData.values ? group.modelData.values[index] : modelData
                                readonly property bool selected: group.current === value
                                objectName: group.modelData.key + "-" + index
                                width: parent.width / group.modelData.labels.length
                                height: 34; radius: 11
                                color: selected ? Style.accent : hit.containsMouse ? Style.raised : "transparent"
                                Behavior on color { ColorAnimation { duration: Style.duration(Style.microMs) } }
                                Text {
                                    anchors.centerIn: parent
                                    width: parent.width - 6
                                    horizontalAlignment: Text.AlignHCenter
                                    font { family: Style.fontFamily; pixelSize: Style.small; bold: option.selected }
                                    fontSizeMode: Text.HorizontalFit; minimumPixelSize: 9
                                    text: option.modelData
                                    color: option.selected ? Style.ink : Style.text
                                }
                                MouseArea {
                                    id: hit
                                    anchors.fill: parent; hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Style.change(group.modelData.key, option.value)
                                }
                            }
                        }
                    }
                }
            }
        }
        Loader {
            id: hubSettings
            width: parent.width
            active: !!prefs.productivity
            sourceComponent: HubSettings { store: prefs.productivity }
        }
    }
}
