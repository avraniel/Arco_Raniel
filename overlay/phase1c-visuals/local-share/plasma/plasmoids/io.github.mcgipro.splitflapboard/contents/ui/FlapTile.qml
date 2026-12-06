import QtQuick

Item {
    id: tile

    required property string value
    required property int textSize
    property real uiScale: 1
    property color tint: "transparent"
    property bool amoled: false
    property bool glass: false
    property bool animated: true
    property string marker: ""
    property string previousValue
    property string displayedValue
    property real fold: 1
    readonly property real foldRadius: (height > 50 * uiScale ? 12 : 8) * uiScale

    Component.onCompleted: displayedValue = value
    onAnimatedChanged: if (!animated) flip.stop()
    onValueChanged: {
        if (displayedValue === "" || displayedValue === value)
            return;
        flip.stop();
        previousValue = displayedValue;
        displayedValue = value;
        if (animated && visible)
            flip.start();
    }

    NumberAnimation {
        id: flip
        target: tile
        property: "fold"
        from: 0
        to: 1
        duration: 280
    }

    component Face: Rectangle {
        required property string label
        width: tile.width
        height: tile.height
        radius: tile.foldRadius
        gradient: Gradient {
            GradientStop { position: 0.0; color: tile.amoled ? "#151515"
                : tile.glass ? "#455164" : Qt.tint("#305c53", tile.tint) }
            GradientStop { position: 0.49; color: tile.amoled ? "#0c0c0c"
                : tile.glass ? "#343f50" : Qt.tint("#2c5b51", tile.tint) }
            GradientStop { position: 0.51; color: tile.amoled ? "#000000"
                : tile.glass ? "#232c3a" : Qt.tint("#204d44", tile.tint) }
            GradientStop { position: 1.0; color: tile.amoled ? "#080808"
                : tile.glass ? "#303b4b" : Qt.tint("#28594e", tile.tint) }
        }
        border.color: tile.amoled ? "#303030"
                : tile.glass ? "#778698" : Qt.tint("#487068", tile.tint)

        Text {
            anchors.centerIn: parent
            width: parent.width - 12 * tile.uiScale
            horizontalAlignment: Text.AlignHCenter
            text: parent.label
            font.pixelSize: Math.max(1, Math.round(tile.textSize * tile.uiScale))
            font.bold: true
            fontSizeMode: Text.HorizontalFit
            minimumPixelSize: Math.max(1, Math.round(8 * tile.uiScale))
            color: "#f4faf8"
            renderType: Text.CurveRendering ?? Text.QtRendering
        }

        Text {
            x: 9 * tile.uiScale
            y: 6 * tile.uiScale
            text: tile.marker
            font.pixelSize: Math.max(1, Math.round(7 * tile.uiScale))
            renderType: Text.CurveRendering ?? Text.QtRendering
            font.bold: true
            color: tile.amoled ? "#c1c1c1"
                : tile.glass ? "#c5e0ff" : Qt.tint("#73edbb", tile.tint)
        }
    }

    Face { label: tile.displayedValue }

    Item {
        y: height
        width: tile.width
        height: tile.height / 2
        clip: true
        visible: flip.running

        Face {
            y: -parent.height
            label: tile.previousValue
        }
    }

    Item {
        y: tile.fold < 0.5 ? 0 : height
        width: tile.width
        height: tile.height / 2
        clip: true
        visible: flip.running
        transform: Rotation {
            origin.x: tile.width / 2
            origin.y: tile.fold < 0.5 ? tile.height / 2 : 0
            axis.x: 1
            axis.y: 0
            axis.z: 0
            angle: tile.fold < 0.5 ? -180 * tile.fold : 180 * (1 - tile.fold)
        }

        Face {
            y: tile.fold < 0.5 ? 0 : -parent.height
            label: tile.fold < 0.5 ? tile.previousValue : tile.displayedValue
        }
    }

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: 2 * tile.uiScale
        color: tile.amoled ? "#2b2b2b"
                : tile.glass ? "#141a24" : Qt.tint("#142f2b", tile.tint)
    }

    Repeater {
        model: 2

        Rectangle {
            required property int index
            x: index === 0 ? 0 : tile.width - width
            anchors.verticalCenter: parent.verticalCenter
            width: 4 * tile.uiScale
            height: 8 * tile.uiScale
            radius: 1 * tile.uiScale
            color: tile.amoled ? "#686868"
                : tile.glass ? "#a9c5e3" : Qt.tint("#51b797", tile.tint)
        }
    }
}
