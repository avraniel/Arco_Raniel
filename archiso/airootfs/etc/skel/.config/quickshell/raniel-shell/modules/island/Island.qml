import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root
    property bool expanded: false
    width: expanded ? Math.min(570, parent.width * 0.9) : 164
    height: expanded ? 236 : 38
    radius: expanded ? 28 : 19
    color: "#101014"
    border.color: expanded ? "#9e3036" : "#393940"
    border.width: 1
    clip: true

    Behavior on width { NumberAnimation { duration: 350; easing.type: Easing.OutBack } }
    Behavior on height { NumberAnimation { duration: 350; easing.type: Easing.OutBack } }
    Behavior on radius { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }
    Behavior on border.color { ColorAnimation { duration: 200 } }

    MouseArea {
        anchors.fill: parent
        onClicked: root.expanded = !root.expanded
    }

    Item {
        anchors.fill: parent
        opacity: root.expanded ? 0 : 1
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 140 } }
        Row {
            anchors.centerIn: parent
            spacing: 10
            Text { text: "●"; color: "#e04848"; font.pixelSize: 12 }
            Text { text: Qt.formatTime(new Date(), "hh:mm"); color: "#f6f6f7"; font.pixelSize: 14; font.bold: true
                Timer { interval: 10000; repeat: true; running: true; onTriggered: parent.text = Qt.formatTime(new Date(), "hh:mm") }
            }
            Text { text: "⌄"; color: "#a7a7ae"; font.pixelSize: 14 }
        }
    }

    Item {
        anchors.fill: parent
        anchors.margins: 22
        opacity: root.expanded && root.height > 200 ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 250 } }
        ColumnLayout {
            anchors.fill: parent
            spacing: 14
            RowLayout {
                Layout.fillWidth: true
                Text { text: "RANIEL SHELL"; color: "#e14949"; font.pixelSize: 15; font.bold: true }
                Item { Layout.fillWidth: true }
                Text { text: "PHASE 0"; color: "#8f8f9b"; font.pixelSize: 11 }
            }
            Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: "#37373f" }
            Text { text: "Caelestia-inspired dashboard"; color: "white"; font.pixelSize: 22; font.bold: true }
            Text { text: "Top-center morph prototype for KDE Plasma Wayland"; color: "#aaaab4"; font.pixelSize: 13 }
            Item { Layout.fillHeight: true }
            Text { text: "Click anywhere to collapse  •  Other modules arrive in later phases"; color: "#777783"; font.pixelSize: 12 }
        }
    }
}
