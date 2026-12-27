pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import "../core"

Item {
    id: root
    property bool expanded: false
    property int maxCollapsed: 4
    readonly property var rawItems: SystemTray.items.values
    readonly property var orderedItems: {
        const urgent = []
        const active = []
        const passive = []
        for (let i = 0; i < rawItems.length; i++) {
            const it = rawItems[i]
            if (!it) continue
            if (it.status === Status.NeedsAttention) urgent.push(it)
            else if (it.status === Status.Active) active.push(it)
            else passive.push(it)
        }
        return urgent.concat(active, passive)
    }
    readonly property bool hasOverflow: orderedItems.length > maxCollapsed
    readonly property var visibleItems: (!hasOverflow || expanded)
        ? orderedItems
        : orderedItems.slice(0, maxCollapsed)
    signal itemHovered(string label, real centerY)
    signal itemHoverEnded()

    width: 38
    height: orderedItems.length > 0 ? trayBox.height : 0
    visible: orderedItems.length > 0
    implicitHeight: height

    function resolveIcon(raw: string): string {
        if (!raw) return ""
        if (raw.startsWith("image://") || raw.startsWith("file://")) return raw
        if (raw.startsWith("/")) return "file://" + raw
        return Quickshell.iconPath(raw, "")
    }

    Rectangle {
        id: trayBox
        width: parent.width
        height: trayCol.implicitHeight + 10
        radius: 19
        color: Style.card
        border.width: 1
        border.color: Style.edgeLine
        Behavior on height { NumberAnimation { duration: Style.duration(Style.microMs); easing.type: Easing.OutCubic } }

        Column {
            id: trayCol
            anchors.horizontalCenter: parent.horizontalCenter
            y: 5
            spacing: 4

            Repeater {
                model: root.visibleItems
                delegate: Rectangle {
                    id: slot
                    required property var modelData
                    readonly property string tipText: modelData.tooltipTitle || modelData.title || modelData.id || "App"
                    readonly property string iconSource: root.resolveIcon(modelData.icon || "")
                    readonly property bool urgent: modelData.status === Status.NeedsAttention
                    width: 28
                    height: 28
                    radius: 10
                    color: hoverTracker.hovered ? Style.raised : (urgent ? Style.selected : "transparent")
                    border.width: urgent ? 1 : 0
                    border.color: urgent ? Style.accent : "transparent"
                    Behavior on color { ColorAnimation { duration: Style.duration(Style.microMs) } }

                    Image {
                        id: trayIcon
                        anchors.centerIn: parent
                        width: 18
                        height: 18
                        sourceSize: Qt.size(36, 36)
                        asynchronous: true
                        smooth: true
                        visible: status === Image.Ready
                        source: slot.iconSource
                        opacity: slot.modelData.status === Status.Passive && !hoverTracker.hovered ? 0.65 : 1.0
                        Behavior on opacity { NumberAnimation { duration: Style.duration(Style.microMs) } }
                    }
                    Text {
                        anchors.centerIn: parent
                        visible: !trayIcon.visible
                        text: slot.tipText.charAt(0).toUpperCase()
                        color: slot.urgent ? Style.accent : Style.text
                        font { family: Style.fontFamily; pixelSize: 12; bold: true }
                    }
                    Rectangle {
                        visible: slot.urgent
                        anchors.top: parent.top
                        anchors.right: parent.right
                        anchors.topMargin: 2
                        anchors.rightMargin: 2
                        width: 6
                        height: 6
                        radius: 3
                        color: Style.accent
                    }

                    HoverHandler {
                        id: hoverTracker
                        onHoveredChanged: {
                            if (hovered) {
                                const pt = slot.mapToItem(root, slot.width / 2, slot.height / 2)
                                root.itemHovered(slot.tipText, pt.y)
                            } else {
                                root.itemHoverEnded()
                            }
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: mouse => {
                            const item = slot.modelData
                            if (!item) return
                            if (mouse.button === Qt.MiddleButton) {
                                item.secondaryActivate()
                            } else if (mouse.button === Qt.RightButton || item.onlyMenu) {
                                const win = slot.QsWindow.window
                                if (item.hasMenu && win) {
                                    const pt = slot.mapToItem(null, slot.width + 6, slot.height / 2)
                                    item.display(win, Math.round(pt.x), Math.round(pt.y))
                                } else {
                                    item.activate()
                                }
                            } else {
                                item.activate()
                            }
                        }
                        onWheel: wheel => {
                            const item = slot.modelData
                            if (!item) return
                            if (wheel.angleDelta.y !== 0) item.scroll(wheel.angleDelta.y, false)
                            else if (wheel.angleDelta.x !== 0) item.scroll(wheel.angleDelta.x, true)
                        }
                    }
                }
            }

            Rectangle {
                visible: root.hasOverflow
                anchors.horizontalCenter: parent.horizontalCenter
                width: 26
                height: 18
                radius: 9
                color: moreHover.hovered ? Style.raised : "transparent"
                Text {
                    anchors.centerIn: parent
                    text: root.expanded ? "▾" : "⋯"
                    color: moreHover.hovered ? Style.accent : Style.muted
                    font { family: Style.fontFamily; pixelSize: 12; bold: true }
                }
                HoverHandler { id: moreHover }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.expanded = !root.expanded
                }
            }
        }
    }
}
