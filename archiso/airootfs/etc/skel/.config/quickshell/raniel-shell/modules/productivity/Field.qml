import QtQuick
import QtQuick.Controls as C
import "../core"
C.TextField {
    id: input
    implicitHeight: 38
    leftPadding: 11
    rightPadding: 11
    color: Style.text
    placeholderTextColor: Style.muted
    selectionColor: Style.accent
    selectedTextColor: Style.ink
    font { family: Style.fontFamily; pixelSize: Style.body }
    selectByMouse: true
    background: Rectangle {
        radius: Math.min(12, Style.radius)
        color: Style.card
        border.color: input.activeFocus ? Style.accent : Style.edgeLine
    }
}
