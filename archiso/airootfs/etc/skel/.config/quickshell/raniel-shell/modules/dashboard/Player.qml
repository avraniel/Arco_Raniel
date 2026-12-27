pragma ComponentBehavior: Bound
import QtQuick
import "../core"
import "."

Rectangle {
    id: card
    required property var player
    required property bool active
    required property bool instant
    property bool compact: false
    readonly property var levels: visualizing ? Services.levels : []
    property bool visualizing: active && !compact && !instant && !!player?.isPlaying
    property color artAccent: Style.accent
    property bool hasArtTint: false
    readonly property color tintColor: hasArtTint ? artAccent : Style.accent
    Behavior on artAccent { ColorAnimation { duration: Style.duration(Style.expandMs) } }
    color: compact ? Style.card : "transparent"
    radius: Style.radius
    border.width: compact ? 1 : 0
    border.color: compact ? (hasArtTint ? Qt.rgba(tintColor.r, tintColor.g, tintColor.b, 0.35) : Style.edgeLine) : "transparent"

    Rectangle {
        visible: card.hasArtTint && card.compact
        anchors.fill: parent
        radius: card.radius
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.rgba(card.tintColor.r, card.tintColor.g, card.tintColor.b, 0.16) }
            GradientStop { position: 1.0; color: "transparent" }
        }
    }

    Demand { owner: Services; service: "audioUsers"; active: card.visualizing }
    Item {
        id: disc
        width: card.compact ? Math.min(card.width - 34, card.height * 0.39) : Math.min(card.width * 0.28, card.height * 0.59)
        height: width
        x: card.compact ? (card.width - width) / 2 : card.width * 0.25 - width / 2
        y: card.compact ? 23 : (card.height - height) / 2
        Rectangle {
            id: halo
            anchors.centerIn: parent
            width: disc.width * (card.visualizing ? 1.32 : 1.18)
            height: width
            radius: width / 2
            visible: card.hasArtTint
            color: Qt.rgba(card.tintColor.r, card.tintColor.g, card.tintColor.b, card.visualizing ? 0.22 : 0.14)
            Behavior on width { NumberAnimation { duration: Style.duration(Style.fadeMs); easing.type: Easing.OutCubic } }
        }
        Repeater {
            model: card.compact ? 0 : 48
            Item {
                required property int index
                anchors.fill: parent
                rotation: index * 7.5
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.top
                    anchors.bottomMargin: 5
                    width: 3; radius: 2
                    Behavior on height { enabled: card.visualizing; NumberAnimation { duration: 45 } }
                    height: 5 + disc.width * 0.26 * (card.levels[parent.index] || 0) / 100
                    color: parent.index % 4 === 0 ? Style.warm : card.tintColor
                }
            }
        }
        Rectangle {
            anchors.fill: parent; radius: width / 2; color: Style.selected
            Text { anchors.centerIn: parent; text: "♫"; color: Style.muted; font.pixelSize: disc.width * 0.42 }
        }
        Canvas {
            id: cover
            anchors.fill: parent
            property string url: card.player?.trackArtUrl?.toString() || ""
            property string loaded: ""
            onUrlChanged: {
                if (loaded) unloadImage(loaded)
                loaded = url
                if (url) loadImage(url)
                else card.hasArtTint = false
                requestPaint()
            }
            onImageLoaded: {
                requestPaint()
                if (!card.instant) artReveal.restart()
            }
            NumberAnimation {
                id: artReveal
                target: cover; property: "opacity"; from: 0; to: 1
                duration: Style.duration(Style.fadeMs)
            }
            function sampleTint(ctx) {
                try {
                    const step = Math.max(4, Math.floor(Math.min(width, height) / 14))
                    const data = ctx.getImageData(0, 0, Math.floor(width), Math.floor(height)).data
                    let bestScore = -1
                    let rSum = 0, gSum = 0, bSum = 0, count = 0
                    let bestR = 0, bestG = 0, bestB = 0
                    for (let i = 0; i < data.length; i += 4 * step) {
                        const a = data[i + 3]
                        if (a < 180) continue
                        const r = data[i] / 255, g = data[i + 1] / 255, b = data[i + 2] / 255
                        const mx = Math.max(r, g, b), mn = Math.min(r, g, b)
                        const d = mx - mn
                        const l = (mx + mn) / 2
                        const s = d === 0 ? 0 : d / (1 - Math.abs(2 * l - 1))
                        rSum += r; gSum += g; bSum += b; count++
                        const score = s * (1 - Math.abs(2 * l - 1))
                        if (s > 0.2 && l > 0.14 && l < 0.88 && score > bestScore) {
                            bestScore = score
                            bestR = r; bestG = g; bestB = b
                        }
                    }
                    if (!count) { card.hasArtTint = false; return }
                    let cr = bestScore > 0 ? bestR : rSum / count
                    let cg = bestScore > 0 ? bestG : gSum / count
                    let cb = bestScore > 0 ? bestB : bSum / count
                    // Lift dark swatches on dark themes or deepen light swatches on Snow White.
                    const lum = 0.299 * cr + 0.587 * cg + 0.114 * cb
                    if (!Style.white && lum < 0.45) {
                        const k = 0.45 / Math.max(0.08, lum)
                        cr = Math.min(1, cr * k + 0.12)
                        cg = Math.min(1, cg * k + 0.12)
                        cb = Math.min(1, cb * k + 0.12)
                    } else if (Style.white && lum > 0.58) {
                        cr *= 0.62; cg *= 0.62; cb *= 0.62
                    }
                    card.artAccent = Qt.rgba(cr, cg, cb, 1)
                    card.hasArtTint = true
                } catch (error) {
                    card.hasArtTint = false
                }
            }
            onPaint: {
                const ctx = getContext("2d")
                ctx.reset()
                if (!url || !isImageLoaded(url)) return
                ctx.beginPath()
                ctx.arc(width / 2, height / 2, width / 2, 0, Math.PI * 2)
                ctx.clip()
                ctx.drawImage(url, 0, 0, width, height)
                sampleTint(ctx)
            }
        }
    }
    Column {
        width: card.compact ? card.width - 20 : card.width * 0.49
        x: card.compact ? 10 : card.width * 0.49
        y: card.compact ? disc.y + disc.height + 16 : (card.height - height) / 2
        spacing: Style.gap
        Text {
            font.family: Style.fontFamily
            width: parent.width; horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight; textFormat: Text.PlainText
            text: card.player?.trackTitle || (card.player?.isPlaying ? "Now playing" : "No track selected")
            font { bold: true; pixelSize: card.compact ? 16 : 22 }
            color: Style.text
        }
        Text {
            font.family: Style.fontFamily
            width: parent.width; horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight; textFormat: Text.PlainText
            text: card.player?.trackArtist || (card.player?.identity && !card.player?.trackTitle && !card.player?.isPlaying ? "Play media in " + card.player.identity : card.player?.identity || "Open a music player")
            color: Style.muted; font.pixelSize: 13
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 6
            Repeater {
                model: 3
                Rectangle {
                    id: control
                    required property int index
                    width: Math.min(42, (parent.parent.width - 12) / 3)
                    height: width; radius: width / 2
                    enabled: !![card.player?.canGoPrevious, card.player?.canTogglePlaying, card.player?.canGoNext][index]
                    scale: hit.pressed ? 0.9 : hit.containsMouse ? 1.06 : 1
                    Behavior on scale { NumberAnimation { duration: Style.duration(Style.microMs) } }
                    opacity: enabled ? 1 : 0.38
                    color: index === 1 ? card.tintColor : hit.containsMouse ? Style.raised : Style.card
                    Text {
                        font.family: Style.fontFamily
                        anchors.centerIn: parent
                        text: ["|◀", card.player?.isPlaying ? "Ⅱ" : "▶", "▶|"][control.index]
                        color: control.index === 1 ? Style.ink : Style.text
                    }
                    MouseArea {
                        id: hit
                        anchors.fill: parent; hoverEnabled: true
                        onClicked: {
                            if (control.index === 0) card.player?.previous()
                            else if (control.index === 1) card.player?.togglePlaying()
                            else card.player?.next()
                        }
                    }
                }
            }
        }
        Text {
            font.family: Style.fontFamily
            anchors.horizontalCenter: parent.horizontalCenter
            visible: card.visualizing && !card.levels.length
            color: Style.muted; font.pixelSize: 11; text: "Waiting for audio"
        }
    }
}
