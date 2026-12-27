pragma ComponentBehavior: Bound
import QtQuick
import "../core"
import "."

Item {
    id: root
    required property bool active
    readonly property var forecast: Services.forecast
    readonly property var hours: forecast.hourly || []
    readonly property var days: forecast.days || []
    readonly property string sunrise: days.length ? String(days[0].sunrise || "").slice(11, 16) : "—"
    readonly property string sunset: days.length ? String(days[0].sunset || "").slice(11, 16) : "—"
    function icon(code) {
        if (code === 0) return "☀"
        if (code <= 2) return "⛅"
        if (code === 3) return "☁"
        if (code <= 48) return "🌫"
        if (code <= 67 || (code >= 80 && code <= 82)) return "🌧"
        if (code <= 77 || code === 85 || code === 86) return "🌨"
        return "⛈"
    }
    function weekday(date, index) { return index === 0 ? "Today" : Qt.formatDate(new Date(date + "T12:00:00"), "ddd") }

    Demand { owner: Services; service: "weatherUsers"; active: root.active }
    Column {
        anchors.fill: parent
        spacing: 10
        Row {
            width: parent.width
            height: 98
            spacing: 10
            Rectangle {
                width: parent.width * 0.57 - 5; height: parent.height
                radius: Style.radius + 3; color: Style.card
                Row {
                    anchors.fill: parent; anchors.margins: 16; spacing: 14
                    Text { text: root.icon(root.forecast.code ?? 3); color: Style.accent; font.pixelSize: 44; anchors.verticalCenter: parent.verticalCenter }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter; spacing: 2
                        Text { text: "⌖  " + Services.city; color: Style.muted; font.family: Style.fontFamily; font.pixelSize: Style.small; elide: Text.ElideRight; width: Math.max(100, parent.parent.width - 80) }
                        Text { text: root.forecast.temperature !== undefined ? root.forecast.temperature + "°C" : Services.reading; color: Style.text; font.family: Style.fontFamily; font.pixelSize: 34; font.bold: true }
                        Text { text: (root.forecast.sky || "Current conditions") + "   ·   Feels like " + (root.forecast.feels ?? "—") + "°"; color: Style.muted; font.family: Style.fontFamily; font.pixelSize: Style.small }
                    }
                }
            }
            Rectangle {
                width: parent.width * 0.43 - 5; height: parent.height
                radius: Style.radius + 3; color: Style.card
                Grid {
                    anchors.fill: parent; anchors.margins: 12
                    columns: 2; rowSpacing: 4; columnSpacing: 2
                    Repeater {
                        model: [
                            { icon: "◉", value: root.forecast.humidity, unit: "%", label: "Humidity" },
                            { icon: "≋", value: root.forecast.wind, unit: " km/h", label: "Wind" },
                            { icon: "♧", value: root.forecast.rain, unit: " mm", label: "Rain" },
                            { icon: "☼", value: root.forecast.uv, unit: "", label: "UV index" },
                            { icon: "↑", value: root.sunrise, unit: "", label: "Sunrise" },
                            { icon: "☾", value: root.sunset, unit: "", label: "Sunset" }
                        ]
                        Row {
                            id: statEntry
                            required property var modelData
                            width: (parent.width - 4) / 2; height: (parent.height - 8) / 3; spacing: 7
                            Rectangle {
                                width: 22; height: 22; radius: 11; color: Style.raised; anchors.verticalCenter: parent.verticalCenter
                                Text { anchors.centerIn: parent; text: statEntry.modelData.icon; color: Style.accent; font.pixelSize: 16 }
                            }
                            Column {
                                anchors.verticalCenter: parent.verticalCenter; spacing: 0
                                Text { text: statEntry.modelData.value === undefined ? "—" : statEntry.modelData.value + statEntry.modelData.unit; color: Style.text; font.family: Style.fontFamily; font.pixelSize: Style.small; font.bold: true }
                                Text { text: statEntry.modelData.label; color: Style.muted; font.family: Style.fontFamily; font.pixelSize: 10 }
                            }
                        }
                    }
                }
            }
        }

        Rectangle {
            width: parent.width; height: 134
            radius: Style.radius + 3; color: Style.card
            Text { x: 16; y: 10; text: "Next hours"; color: Style.text; font.family: Style.fontFamily; font.bold: true; font.pixelSize: Style.small }
            Row {
                anchors.top: parent.top; anchors.topMargin: 34; width: parent.width - 20; x: 10; height: 66
                Repeater {
                    model: root.hours
                    Column {
                        id: hourEntry
                        required property var modelData
                        width: parent.width / Math.max(1, root.hours.length); spacing: 3
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: hourEntry.modelData.temperature + "°"; color: Style.text; font.pixelSize: Style.small; font.bold: true }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: root.icon(hourEntry.modelData.code); color: Style.accent; font.pixelSize: 17 }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: hourEntry.modelData.time; color: Style.muted; font.pixelSize: 10 }
                    }
                }
            }
            Canvas {
                id: hourlyTrend
                anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
                anchors.leftMargin: 28; anchors.rightMargin: 28; height: 32
                onPaint: {
                    const ctx = getContext("2d"); ctx.clearRect(0, 0, width, height)
                    const values = root.hours.map(h => Number(h.temperature)).filter(Number.isFinite)
                    if (values.length < 2) return
                    const low = Math.min(...values) - 1, high = Math.max(...values) + 1
                    ctx.beginPath()
                    values.forEach((v, i) => {
                        const x = i * width / (values.length - 1), y = height - 4 - (v - low) / Math.max(1, high - low) * (height - 8)
                        if (i === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y)
                    })
                    ctx.strokeStyle = Style.accent; ctx.lineWidth = 2; ctx.stroke()
                }
                Connections { target: root; function onForecastChanged() { hourlyTrend.requestPaint() } }
            }
        }

        Row {
            width: parent.width; height: Math.max(72, parent.height - 252); spacing: 8
            Repeater {
                model: root.days
                Rectangle {
                    required property int index
                    required property var modelData
                    width: (parent.width - 32) / Math.max(1, root.days.length); height: parent.height
                    radius: Style.radius; color: Style.card
                    Column {
                        anchors.centerIn: parent; spacing: 3
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: root.weekday(modelData.date, index); color: Style.muted; font.pixelSize: 10; font.bold: true }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: root.icon(modelData.code); color: Style.accent; font.pixelSize: 20 }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.high + "°  " + modelData.low + "°"; color: Style.text; font.pixelSize: 10 }
                    }
                    Rectangle { anchors.bottom: parent.bottom; anchors.bottomMargin: 6; anchors.horizontalCenter: parent.horizontalCenter; width: parent.width * 0.72; height: 3; radius: 2; color: Style.raised }
                }
            }
        }
    }
}
