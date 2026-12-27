import QtQuick
import QtCore
import "../core"

Item {
    width: 22; height: 22
    Image {
        id: icon
        anchors.fill: parent
        sourceSize: Qt.size(44, 44)
        source: StandardPaths.locate(StandardPaths.GenericDataLocation, "icons/kiro-whitesur/apps/scalable/codex-desktop.svg")
        visible: status === Image.Ready
    }
    Text {
        anchors.centerIn: parent
        visible: !icon.visible
        text: ">_"
        color: Style.accent
        font { family: "monospace"; pixelSize: 14; bold: true }
    }
}
