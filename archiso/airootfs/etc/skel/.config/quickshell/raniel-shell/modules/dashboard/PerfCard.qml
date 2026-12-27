import QtQuick
import QtQuick.Shapes
import "../core"

Rectangle {
    id: root
    required property string title
    required property string subtitle
    required property var value
    required property color accent
    required property string stat1
    required property string value1
    required property string stat2
    required property string value2
    required property var history
    radius: Style.radius + 3
    color: Style.card

    Column {
        anchors.fill: parent; anchors.margins: 12; spacing: 6
        Row {
            width: parent.width; height: 36; spacing: 8
            Rectangle {
                width: 32; height: 32; radius: 11; color: Style.raised
                Text { anchors.centerIn: parent; text: root.title === "CPU" ? "▣" : root.title === "GPU" ? "▦" : "▤"; color: root.accent; font.pixelSize: 17 }
            }
            Column {
                width: parent.width - 40; anchors.verticalCenter: parent.verticalCenter; spacing: 1
                Text { text: root.title; color: Style.text; font.bold: true; font.family: Style.fontFamily; font.pixelSize: Style.small }
                Text { text: root.subtitle; color: Style.muted; font.family: Style.fontFamily; font.pixelSize: 9; elide: Text.ElideRight; width: parent.width }
            }
        }
        Row {
            width: parent.width; height: Math.max(72, parent.height - 96); spacing: 8
            Item {
                width: Math.min(parent.width * 0.42, height); height: parent.height
                Shape {
                    id: gaugeRing
                    anchors.centerIn: parent; width: Math.min(parent.width, parent.height); height: width
                    ShapePath { fillColor: "transparent"; strokeColor: Style.raised; strokeWidth: 7; capStyle: ShapePath.RoundCap
                        PathAngleArc { centerX: gaugeRing.width/2; centerY: centerX; radiusX: centerX - 5; radiusY: radiusX; startAngle: 130; sweepAngle: 280 }
                    }
                    ShapePath { fillColor: "transparent"; strokeColor: root.accent; strokeWidth: 7; capStyle: ShapePath.RoundCap
                        PathAngleArc { centerX: gaugeRing.width/2; centerY: centerX; radiusX: centerX - 5; radiusY: radiusX; startAngle: 130; sweepAngle: 280 * Math.min(1, Math.max(0, (root.value ?? 0) / 100)) }
                    }
                    Text { anchors.centerIn: parent; text: root.value == null ? "—" : root.value + "%"; color: Style.text; font.bold: true; font.pixelSize: Math.min(parent.width * 0.23, 18) }
                }
            }
            Column {
                width: parent.width - parent.children[0].width - 8; anchors.verticalCenter: parent.verticalCenter; spacing: 8
                Column {
                    spacing: 1
                    Text { text: root.stat1; color: Style.muted; font.pixelSize: 9 }
                    Text { text: root.value1; color: Style.text; font.bold: true; font.pixelSize: 11; elide: Text.ElideRight; width: parent.width }
                }
                Column {
                    spacing: 1
                    Text { text: root.stat2; color: Style.muted; font.pixelSize: 9 }
                    Text { text: root.value2; color: Style.text; font.bold: true; font.pixelSize: 11; elide: Text.ElideRight; width: parent.width }
                }
            }
        }
        Canvas {
            id: usageTrend
            width: parent.width; height: 28
            onPaint: {
                const ctx = getContext("2d"); ctx.clearRect(0,0,width,height)
                ctx.strokeStyle = "#334b4147"; ctx.lineWidth = 1
                for (let x = 0; x < width; x += 16) { ctx.beginPath(); ctx.moveTo(x,0); ctx.lineTo(x,height); ctx.stroke() }
                for (let y = 0; y < height; y += 12) { ctx.beginPath(); ctx.moveTo(0,y); ctx.lineTo(width,y); ctx.stroke() }
                const values = root.history || []; if (values.length < 2) return
                ctx.beginPath(); values.forEach((v,i)=>{const x=i*width/(values.length-1),y=height-2-Math.min(100,Math.max(0,v))*0.22;if(i===0)ctx.moveTo(x,y);else ctx.lineTo(x,y)})
                ctx.strokeStyle=root.accent;ctx.lineWidth=2;ctx.stroke()
            }
            Connections { target: root; function onHistoryChanged() { usageTrend.requestPaint() } }
        }
    }
}
