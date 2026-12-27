import QtQuick
import QtQuick.Controls as C
import "../core"

C.Button {
    id: control
    property bool selected: false
    property bool primary: false
    hoverEnabled: true
    implicitHeight: 32
    implicitWidth: label.implicitWidth + 18
    opacity: enabled ? 1 : 0.45
    padding: 0
    contentItem: Text {
        id: label
        text: control.text
        textFormat: Text.PlainText
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
        color: control.primary ? Style.ink : control.selected ? Style.accent : Style.text
        font { family: Style.fontFamily; pixelSize: Style.small; bold: true }
    }
    background: Rectangle {
        radius: Math.min(12, Style.radius)
        color: control.primary ? Style.accent : control.selected ? Style.selected : control.hovered ? Style.raised : Style.card
        border.color: control.visualFocus || control.selected ? Style.accent : Style.edgeLine
        Behavior on color { ColorAnimation { duration: Style.duration(120) } }
    }
}
