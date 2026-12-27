import QtQuick
import "../core"
import QtQuick.Shapes

Item {
    id: gauge
    required property string title
    required property var value
    required property color accent
    required property bool instant
    property string unit: "%"
    property string detail: ""
    property real fraction: Math.min(1, Math.max(0, (value ?? 0) / 100))
    Behavior on fraction {
        enabled: !gauge.instant
        NumberAnimation { duration: Style.duration(420); easing.type: Easing.OutCubic }
    }
    Shape {
        id: ring
        anchors.centerIn: parent
        width: Math.min(parent.width - 10, parent.height - 10)
        height: width
        ShapePath {
            fillColor: "transparent"; strokeColor: Style.raised; strokeWidth: 9
            capStyle: ShapePath.RoundCap
            PathAngleArc {
                centerX: ring.width / 2; centerY: centerX
                radiusX: centerX - 6; radiusY: radiusX
                startAngle: 130; sweepAngle: 280
            }
        }
        ShapePath {
            fillColor: "transparent"; strokeColor: gauge.accent; strokeWidth: 9
            capStyle: ShapePath.RoundCap
            PathAngleArc {
                centerX: ring.width / 2; centerY: centerX
                radiusX: centerX - 6; radiusY: radiusX
                startAngle: 130; sweepAngle: 280 * gauge.fraction
            }
        }
        Column {
            anchors.centerIn: parent
            spacing: 5
            Text {
                font.family: Style.fontFamily
                anchors.horizontalCenter: parent.horizontalCenter
                text: gauge.value == null ? "—" : gauge.value + gauge.unit
                color: Style.text; font.pixelSize: Math.round(ring.width * 0.18)
            }
            Text {
                font.family: Style.fontFamily
                anchors.horizontalCenter: parent.horizontalCenter
                text: gauge.title; color: Style.muted; font.pixelSize: Style.small
            }
        }
        Text {
            font.family: Style.fontFamily
            anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom
            color: gauge.accent; text: gauge.detail; font.pixelSize: Style.small
        }
    }
}
