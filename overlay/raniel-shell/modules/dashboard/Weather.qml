import QtQuick
import "../core"
import "."

Rectangle {
    id: weather
    required property bool active
    readonly property string city: Services.city
    readonly property string reading: Services.reading
    radius: Style.radius
    color: Style.raised
    Demand { owner: Services; service: "weatherUsers"; active: weather.active }
    Column {
        anchors.centerIn: parent
        width: parent.width - 14
        spacing: 4
        Text {
            font.family: Style.fontFamily
            width: parent.width; horizontalAlignment: Text.AlignHCenter
            color: Style.accent; font.pixelSize: 13; elide: Text.ElideRight
            text: weather.city
        }
        Text {
            font.family: Style.fontFamily
            width: parent.width; horizontalAlignment: Text.AlignHCenter
            color: Style.text; font.pixelSize: 19; font.bold: true
            fontSizeMode: Text.HorizontalFit; minimumPixelSize: 10
            text: weather.reading
        }
        Text {
            font.family: Style.fontFamily
            anchors.horizontalCenter: parent.horizontalCenter
            text: "Open-Meteo"; color: Style.muted; font.pixelSize: 10
            MouseArea { anchors.fill: parent; onClicked: Qt.openUrlExternally("https://open-meteo.com/") }
        }
    }
}
