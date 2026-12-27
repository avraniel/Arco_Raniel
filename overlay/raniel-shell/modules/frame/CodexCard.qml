pragma ComponentBehavior: Bound
import QtQuick
import "../core"

Rectangle {
    id: card
    required property var usage
    required property bool expanded
    width: 276
    height: content.height + 36
    radius: Math.min(20, Style.corner)
    color: Style.surface
    border.color: Style.edgeLine
    visible: opacity > 0
    opacity: expanded ? 1 : 0
    scale: expanded ? 1 : 0.94
    transformOrigin: Item.TopLeft
    Behavior on opacity { NumberAnimation { duration: Style.duration(Style.microMs) } }
    Behavior on scale { NumberAnimation { duration: Style.duration(200); easing.type: Easing.OutCubic } }

    component Label: Text {
        font.family: Style.fontFamily
        font.pixelSize: Style.small
        color: Style.muted
        textFormat: Text.PlainText
    }
    Column {
        id: content
        x: 18
        y: 18
        width: parent.width - 36
        spacing: 16
        Item {
            width: parent.width
            height: 24
            CodexIcon { anchors.verticalCenter: parent.verticalCenter }
            Label {
                x: 30
                anchors.verticalCenter: parent.verticalCenter
                text: "Codex"
                color: Style.text
                font { pixelSize: Style.heading; bold: true }
            }
            Rectangle {
                anchors.right: parent.right
                width: Math.min(130, plan.implicitWidth + 20)
                height: 24
                radius: 12
                color: Style.selected
                visible: !!card.usage.plan
                Label {
                    id: plan
                    anchors.centerIn: parent
                    width: parent.width - 20
                    elide: Text.ElideRight
                    text: card.usage.plan ?? ""
                    color: Style.accent
                    font.bold: true
                }
            }
        }
        Rectangle { width: parent.width; height: 1; color: Style.edgeLine }
        Repeater {
            model: ["primary", "secondary"]
            delegate: Column {
                id: row
                required property string modelData
                readonly property var quota: card.usage[modelData]
                readonly property int minutes: quota?.minutes ?? 0
                readonly property color tint: (quota?.left ?? 100) <= 10 ? "#ffb454"
                    : modelData === "primary" ? Style.accent : Style.text
                width: content.width
                spacing: 7
                Item {
                    width: parent.width
                    height: 20
                    Label {
                        text: !row.quota ? (row.modelData === "primary" ? "Primary" : "Secondary")
                            : row.minutes === 10080 ? "Weekly limit"
                            : row.minutes % 60 === 0 ? row.minutes / 60 + "-hour limit" : row.minutes + "-minute limit"
                        color: Style.text
                        font { pixelSize: Style.body; bold: true }
                    }
                    Label {
                        anchors.right: parent.right
                        text: row.quota ? Math.floor(row.quota.left) + "% left" : "—"
                        color: row.tint
                        font { pixelSize: Style.body; bold: true }
                    }
                }
                Rectangle {
                    width: parent.width
                    height: 6
                    radius: 3
                    color: Style.edgeLine
                    Rectangle {
                        width: card.expanded ? parent.width * (row.quota?.left ?? 0) / 100 : 0
                        height: parent.height
                        radius: 3
                        color: row.tint
                        Behavior on width { NumberAnimation { duration: Style.duration(320); easing.type: Easing.OutCubic } }
                    }
                }
                Label {
                    text: row.quota ? "Resets " + Qt.formatDateTime(new Date(row.quota.reset * 1000), "ddd, d MMM · HH:mm")
                        : "Waiting for Codex usage data"
                }
            }
        }
    }
}
