pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import "../core"

Item {
    id: root
    required property Events events
    property bool expanded: false
    property bool previewEnabled: true
    property int previewMs: Style.previewMs
    property var previewItem: null
    property var previewIds: []
    readonly property var displayed: previewIds.length
        ? events.notices.filter(n => previewIds.includes(n.number))
        : (previewItem ? [previewItem] : events.notices)
    readonly property bool hasCriticalPreview: previewIds.length > 0
        && displayed.some(n => n.urgency === 2)

    onWidthChanged: if (!expanded && width === trigger) {
        previewItem = null
        previewIds = []
    }
    Connections {
        target: root.events
        function onPreviewRequested() {
            if (!root.previewEnabled || hover.hovered) return
            const latest = root.events.notices[0]
            if (!latest) return
            closeDelay.stop()
            root.previewItem = latest
            root.previewIds = [latest.number, ...root.previewIds.filter(id => id !== latest.number)].slice(0, 3)
            root.expanded = true
            history.positionViewAtBeginning()
            if (root.hasCriticalPreview) preview.stop()
            else preview.restart()
        }
        function onNoticeDismissed(number) {
            if (root.previewIds.includes(number)) {
                root.previewIds = root.previewIds.filter(id => id !== number)
                if (!root.previewIds.length) {
                    root.previewItem = null
                    preview.stop()
                    if (!hover.hovered) root.expanded = false
                }
            }
        }
        function onNoticesChanged() {
            if (root.previewIds.length) {
                const kept = root.previewIds.filter(id => root.events.notices.some(n => n.number === id))
                if (kept.length !== root.previewIds.length) root.previewIds = kept
                if (kept.length) root.previewItem = root.events.notices.find(n => n.number === kept[0]) || null
            }
            if (!root.events.notices.length && (root.previewItem || root.previewIds.length)) {
                root.previewItem = null
                root.previewIds = []
                preview.stop()
                if (!hover.hovered) root.expanded = false
            }
        }
    }
    Timer {
        id: preview
        interval: root.previewMs
        onTriggered: if (!hover.hovered && !root.hasCriticalPreview) root.expanded = false
    }
    readonly property int trigger: Style.border
    readonly property int radius: Math.min(Style.corner, Math.floor((width - trigger) / 2))
    readonly property int targetWidth: Math.min(356, parent.width - 80)
    anchors.right: parent.right
    y: 58
    width: trigger + Math.round((targetWidth - trigger) * morph.progress)
    height: Math.min(parent.height - 116, Math.max(displayed.length ? 124 : 164, 72 + Math.ceil(history.contentHeight)))
    Behavior on height { NumberAnimation { duration: Style.duration(Style.fadeMs); easing.type: Style.switchCurve } }
    Morph { id: morph; opened: root.expanded; revealMs: Style.notificationMs }
    HoverHandler {
        id: hover
        onHoveredChanged: {
            if (hovered) {
                preview.stop()
                root.previewItem = null
                root.previewIds = []
                closeDelay.stop()
                root.expanded = true
            } else closeDelay.restart()
        }
    }
    Timer { id: closeDelay; interval: 230; onTriggered: root.expanded = false }
    EdgeSurface {
        x: 0
        width: root.width - root.trigger
        height: root.height
        radius: root.radius
        mirror: true
    }
    Item {
        anchors.fill: parent
        anchors.margins: Style.padding
        clip: true
        visible: root.width > 40
        opacity: morph.opacity
        enabled: root.expanded
        Item {
            width: root.targetWidth - 2 * Style.padding
            height: parent.height
            Text {
                text: "Notifications"
                color: Style.text
                font { pixelSize: Style.heading; bold: true; family: Style.fontFamily }
            }
            Text {
                anchors.right: parent.right
                text: "Clear"
                visible: !root.previewIds.length && root.events.notices.length > 0
                color: Style.accent
                font { family: Style.fontFamily; pixelSize: Style.small; bold: true }
                MouseArea {
                    anchors.fill: parent; anchors.margins: -6
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.events.clear()
                }
            }
            Text {
                visible: !root.events.notices.length
                anchors.centerIn: parent
                text: root.events.available ? "No recent notifications" : "Notification service unavailable"
                color: Style.muted
                font { family: Style.fontFamily; pixelSize: Style.body }
            }
            ListView {
                id: history
                y: 36
                width: parent.width
                height: Math.max(0, parent.height - y)
                clip: true
                spacing: 8
                model: root.displayed
                add: Transition {
                    NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Style.duration(Style.fadeMs) }
                }
                delegate: Rectangle {
                    id: card
                    required property var modelData
                    readonly property bool critical: modelData.urgency === 2
                    readonly property var actions: modelData.actions || []
                    readonly property string iconSource: modelData.image
                        ? modelData.image
                        : (modelData.appIcon ? Quickshell.iconPath(modelData.appIcon, "") : "")
                    width: ListView.view.width
                    height: contentCol.implicitHeight + 22
                    radius: Style.radius
                    color: Style.card
                    border.width: critical ? 1 : 0
                    border.color: critical ? Style.accent : "transparent"

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.events.invokeAction(card.modelData, "default")
                    }

                    Column {
                        id: contentCol
                        x: 12
                        y: 11
                        width: parent.width - 24
                        spacing: 6

                        Row {
                            width: parent.width
                            spacing: 10
                            Rectangle {
                                visible: iconImg.status === Image.Ready
                                width: 34; height: 34; radius: 9
                                color: Style.raised
                                clip: true
                                Image {
                                    id: iconImg
                                    anchors.fill: parent
                                    fillMode: Image.PreserveAspectCrop
                                    asynchronous: true
                                    sourceSize: Qt.size(68, 68)
                                    source: card.iconSource
                                }
                            }
                            Column {
                                width: parent.width - (iconImg.status === Image.Ready ? 44 : 0) - 24
                                spacing: 2
                                Text {
                                    width: parent.width; elide: Text.ElideRight; textFormat: Text.PlainText
                                    text: card.modelData.app || "Notification"
                                    color: Style.accent
                                    font { family: Style.fontFamily; pixelSize: Style.small; bold: true }
                                }
                                Text {
                                    width: parent.width; elide: Text.ElideRight; textFormat: Text.PlainText
                                    visible: text.length > 0
                                    text: card.modelData.title || ""
                                    color: Style.text
                                    font { family: Style.fontFamily; pixelSize: Style.body; bold: true }
                                }
                            }
                            Text {
                                width: 18; height: 22
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignTop
                                text: "×"
                                color: dismissHit.containsMouse ? Style.accent : Style.muted
                                font { family: Style.fontFamily; pixelSize: 18 }
                                MouseArea {
                                    id: dismissHit
                                    anchors.fill: parent; anchors.margins: -5
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.events.dismiss(card.modelData)
                                }
                            }
                        }

                        Text {
                            width: parent.width
                            visible: text.length > 0
                            text: card.modelData.body || ""
                            textFormat: Text.PlainText
                            wrapMode: Text.WordWrap
                            maximumLineCount: 4
                            elide: Text.ElideRight
                            color: Style.muted
                            font { family: Style.fontFamily; pixelSize: Style.small }
                        }

                        Flow {
                            width: parent.width
                            visible: card.actions.length > 0
                            spacing: 6
                            Repeater {
                                model: card.actions
                                Rectangle {
                                    id: actionBtn
                                    required property var modelData
                                    width: Math.min(parent.width, actionLabel.implicitWidth + 20)
                                    height: 28
                                    radius: 9
                                    color: actionHit.containsMouse ? Style.accent : Style.raised
                                    Behavior on color { ColorAnimation { duration: Style.duration(Style.microMs) } }
                                    Text {
                                        id: actionLabel
                                        anchors.centerIn: parent
                                        width: Math.min(implicitWidth, actionBtn.parent.width - 20)
                                        elide: Text.ElideRight
                                        textFormat: Text.PlainText
                                        text: actionBtn.modelData.text
                                        color: actionHit.containsMouse ? Style.ink : Style.text
                                        font { family: Style.fontFamily; pixelSize: Style.small; bold: true }
                                    }
                                    MouseArea {
                                        id: actionHit
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.events.invokeAction(card.modelData, actionBtn.modelData.id)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
