import QtCore
import QtQuick
import QtQuick.Layouts

Item {
    id: board

    property date now: new Date()

    property bool use24Hour: false
    property bool showWeekday: true
    property bool showDate: true
    property bool showSeconds: true
    property bool animateTiles: true
    property int colorTheme: 0

    readonly property int idealWidth: showDate || showSeconds ? 300 : 206
    readonly property int headingHeight: showWeekday ? 42 : 0
    readonly property int idealHeight: 122 + headingHeight
    readonly property real uiScale: Math.min(width / idealWidth, height / idealHeight)

    // Plasma's desktop view publishes the extracted color as each wallpaper loads.
    readonly property color wallpaperAccent: {
        const desktop = Window.window;
        return desktop && desktop.accentColor !== undefined ? desktop.accentColor : "transparent";
    }
    readonly property color shadedAccent: Qt.darker(wallpaperAccent.a > 0
        ? wallpaperAccent : systemPalette.highlight, 1.8)
    readonly property color tint: {
        switch (colorTheme) {
        case 1: return "#90935e26";
        case 2: return "#80323c80";
        case 3: return Qt.rgba(shadedAccent.r, shadedAccent.g, shadedAccent.b, 0.8);
        default: return "transparent";
        }
    }

    readonly property bool amoled: colorTheme === 4
    readonly property bool glass: colorTheme === 5

    Layout.minimumWidth: idealWidth * 0.7
    Layout.minimumHeight: idealHeight * 0.7
    Layout.preferredWidth: idealWidth
    Layout.preferredHeight: idealHeight

    SystemPalette {
        id: systemPalette
        colorGroup: SystemPalette.Active
    }

    FontLoader {
        id: weekdayFont
        source: StandardPaths.locate(StandardPaths.GenericDataLocation,
                                     "plasma/plasmoids/com.github.prayag2.modernclock/contents/fonts/Anurati.otf")
    }

    Timer {
        interval: 100
        running: board.visible
        repeat: true
        triggeredOnStart: true
        onTriggered: board.now = new Date()
    }

    component ClockTile: FlapTile {
        tint: board.tint
        animated: board.animateTiles
        uiScale: board.uiScale
        amoled: board.amoled
        glass: board.glass
    }

    Item {
        anchors.centerIn: parent
        width: board.idealWidth * board.uiScale
        height: board.idealHeight * board.uiScale

        Rectangle {
            anchors.fill: parent
            radius: 11 * board.uiScale
            color: board.amoled ? "#000000"
                : board.glass ? "#88101825" : Qt.tint("#171e1d", board.tint)
        }

        ShapeBackdrop {
            visible: !board.amoled && !board.glass
            anchors.fill: parent
            tint: board.tint
            cornerRadius: 10 * board.uiScale
        }

        Rectangle {
            anchors.fill: parent
            radius: 11 * board.uiScale
            color: "transparent"
            border.color: board.amoled ? "#303030"
                : board.glass ? "#9abac9dc" : Qt.tint("#2c514a", board.tint)
        }

        Text {
            visible: board.showWeekday
            y: 10 * board.uiScale
            anchors.horizontalCenter: parent.horizontalCenter
            width: parent.width - 24 * board.uiScale
            height: 32 * board.uiScale
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            text: Qt.locale().toString(board.now, "dddd").toLocaleUpperCase()
            font.pixelSize: Math.max(1, Math.round(28 * board.uiScale))
            font.family: weekdayFont.status === FontLoader.Ready
                ? weekdayFont.name : Qt.application.font.family
            font.weight: weekdayFont.status === FontLoader.Ready ? Font.Normal : Font.DemiBold
            font.letterSpacing: (weekdayFont.status === FontLoader.Ready ? 5 : 3) * board.uiScale
            fontSizeMode: Text.HorizontalFit
            minimumPixelSize: Math.max(1, Math.round(10 * board.uiScale))
            color: "#fffdf9"
            renderType: Text.CurveRendering ?? Text.QtRendering
        }

        Rectangle {
            visible: board.showWeekday
            x: 12 * board.uiScale
            y: 48 * board.uiScale
            width: parent.width - 24 * board.uiScale
            height: 1 * board.uiScale
            color: board.amoled ? "#393939"
                : board.glass ? "#91acbccf" : Qt.tint("#487068", board.tint)
            opacity: 0.65
        }

        Item {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: 122 * board.uiScale

            ClockTile {
                x: 12 * board.uiScale
                y: 18 * board.uiScale
                width: 88 * board.uiScale
                height: 87 * board.uiScale
                value: board.use24Hour ? Qt.formatDateTime(board.now, "HH")
                    : String(board.now.getHours() % 12 || 12).padStart(2, "0")
                marker: board.use24Hour ? "" : Qt.formatDateTime(board.now, "AP")
                textSize: 48
            }

            ClockTile {
                x: 106 * board.uiScale
                y: 18 * board.uiScale
                width: 88 * board.uiScale
                height: 87 * board.uiScale
                value: Qt.formatDateTime(board.now, "mm")
                textSize: 48
            }

            ClockTile {
                x: 203 * board.uiScale
                y: 18 * board.uiScale
                width: 85 * board.uiScale
                height: (board.showSeconds ? 43 : 87) * board.uiScale
                visible: board.showDate
                value: Qt.locale().toString(board.now, "dd MMM").toUpperCase()
                textSize: 15
            }

            ClockTile {
                x: 203 * board.uiScale
                y: (board.showDate ? 66 : 18) * board.uiScale
                width: 85 * board.uiScale
                height: (board.showDate ? 39 : 87) * board.uiScale
                visible: board.showSeconds
                value: Qt.formatDateTime(board.now, "ss") + "s"
                textSize: 15
            }
        }
    }
}
