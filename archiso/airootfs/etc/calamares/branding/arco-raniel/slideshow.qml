import QtQuick 2.15

Rectangle {
    id: slideshow

    width: 800
    height: 450
    color: "#101216"
    clip: true

    property bool showLake: false

    Image {
        anchors.fill: parent
        source: "mountain-ridge.jpg"
        fillMode: Image.PreserveAspectCrop
    }

    Image {
        id: lake

        anchors.fill: parent
        source: "alpine-lake.jpg"
        fillMode: Image.PreserveAspectCrop
        opacity: slideshow.showLake && status === Image.Ready ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: 650
                easing.type: Easing.InOutQuad
            }
        }
    }

    Timer {
        interval: 8000
        repeat: true
        running: slideshow.visible && lake.status === Image.Ready
        onTriggered: slideshow.showLake = !slideshow.showLake
    }

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: parent.height * 0.45

        gradient: Gradient {
            GradientStop { position: 0; color: "transparent" }
            GradientStop { position: 1; color: "#e6101216" }
        }
    }

    Text {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: Math.max(12, Math.round(parent.width * 0.045))
        text: qsTr("Installing Arco_Raniel…")
        color: "white"
        font.pixelSize: Math.min(32, Math.max(16, parent.width * 0.045))
        font.weight: Font.DemiBold
        wrapMode: Text.WordWrap
    }
}
