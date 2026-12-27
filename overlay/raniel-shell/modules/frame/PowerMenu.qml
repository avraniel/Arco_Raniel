pragma ComponentBehavior: Bound
import QtQuick
import Quickshell.Io
import "../core"

Item {
    id: root
    property bool expanded: false
    property string confirming: ""
    property string errorMessage: ""
    property var command: []
    property real transitionOpacity: expanded ? 1 : 0
    signal closed()

    anchors.fill: parent
    visible: expanded || transitionOpacity > 0.01
    enabled: expanded
    z: 1000
    Behavior on transitionOpacity {
        NumberAnimation {
            duration: Style.duration(root.expanded ? Style.expandMs : Style.collapseMs)
            easing.type: root.expanded ? Style.openCurve : Style.closeCurve
        }
    }

    function dismiss() {
        expanded = false
        confirming = ""
        errorMessage = ""
        closed()
    }
    function request(action: string) {
        errorMessage = ""
        if (action === "Lock") {
            command = ["qdbus6", "org.freedesktop.ScreenSaver", "/ScreenSaver", "Lock"]
            actionProcess.running = true
        } else {
            confirming = action
        }
    }
    function confirm() {
        switch (confirming) {
        case "Suspend": command = ["systemctl", "suspend"]; break
        case "Log out": command = ["qdbus6", "org.kde.Shutdown", "/Shutdown", "org.kde.Shutdown.logout"]; break
        case "Restart": command = ["qdbus6", "org.kde.Shutdown", "/Shutdown", "org.kde.Shutdown.logoutAndReboot"]; break
        case "Shut down": command = ["qdbus6", "org.kde.Shutdown", "/Shutdown", "org.kde.Shutdown.logoutAndShutdown"]; break
        default: return
        }
        actionProcess.running = true
    }

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Escape) {
            if (root.confirming) root.confirming = ""
            else root.dismiss()
            event.accepted = true
        }
    }
    onExpandedChanged: if (expanded) Qt.callLater(() => root.forceActiveFocus())

    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0.04, 0.03, 0.05, 0.7 * root.transitionOpacity)
        MouseArea { anchors.fill: parent; onClicked: root.dismiss() }
    }

    Rectangle {
        id: card
        width: Math.min(472, Math.max(300, parent.width - 40))
        height: root.confirming ? 316 : 424
        anchors.centerIn: parent
        radius: 30
        color: Style.white ? "#fffffe" : Style.glass ? "#f0201b24" : "#f0181419"
        border.width: 1
        border.color: Style.accent
        scale: 0.94 + 0.06 * root.transitionOpacity
        opacity: root.transitionOpacity
        MouseArea { anchors.fill: parent; onClicked: {} }

        Column {
            anchors.fill: parent
            anchors.margins: 24
            spacing: 14
            Row {
                width: parent.width
                spacing: 12
                Rectangle {
                    width: 48; height: 48; radius: 16
                    color: Style.selected
                    Text { anchors.centerIn: parent; text: "⏻"; color: Style.accent; font.pixelSize: 28 }
                }
                Column {
                    width: parent.width - 120
                    anchors.verticalCenter: parent.verticalCenter
                    Text {
                        width: parent.width
                        elide: Text.ElideRight
                        text: root.confirming ? root.confirming + "?" : "Power menu"
                        color: Style.text; font.family: Style.fontFamily
                        font.pixelSize: 21; font.bold: true
                    }
                    Text {
                        width: parent.width
                        elide: Text.ElideRight
                        text: root.confirming ? "Confirm this session action" : "Choose an action for this session"
                        color: Style.muted; font.family: Style.fontFamily; font.pixelSize: Style.small
                    }
                }
                Item { width: 0; height: 40 }
                Rectangle {
                    width: 36; height: 36; radius: 12
                    color: closeHit.containsMouse ? Style.raised : "transparent"
                    Text { anchors.centerIn: parent; text: "×"; color: Style.muted; font.pixelSize: 23 }
                    MouseArea { id: closeHit; anchors.fill: parent; hoverEnabled: true; onClicked: root.dismiss() }
                }
            }
            Rectangle { width: parent.width; height: 1; color: "#40f0cbd2" }

            Grid {
                visible: !root.confirming
                width: parent.width
                columns: 2
                spacing: 10
                Repeater {
                    model: [
                        { title: "Lock", icon: "◉", detail: "Lock this screen" },
                        { title: "Suspend", icon: "☾", detail: "Sleep until resumed" },
                        { title: "Log out", icon: "⇥", detail: "End this Plasma session" },
                        { title: "Restart", icon: "↻", detail: "Restart the computer" }
                    ]
                    Rectangle {
                        id: option
                        required property var modelData
                        width: (parent.parent.width - 10) / 2
                        height: 78
                        radius: 18
                        color: optionHit.containsMouse ? Style.raised : Style.card
                        border.color: optionHit.containsMouse ? Style.accent : "#22f0cbd2"
                        Behavior on color { ColorAnimation { duration: Style.duration(Style.microMs) } }
                        Row {
                            anchors.fill: parent; anchors.margins: 13; spacing: 11
                            Rectangle {
                                width: 40; height: 40; radius: 14
                                anchors.verticalCenter: parent.verticalCenter
                                color: Style.selected
                                Text { anchors.centerIn: parent; text: option.modelData.icon; color: Style.accent; font.pixelSize: 23 }
                            }
                            Column {
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 3
                                Text { text: option.modelData.title; color: Style.text; font.family: Style.fontFamily; font.bold: true }
                                Text { text: option.modelData.detail; color: Style.muted; font.family: Style.fontFamily; font.pixelSize: 10 }
                            }
                        }
                        MouseArea { id: optionHit; anchors.fill: parent; hoverEnabled: true; onClicked: root.request(option.modelData.title) }
                    }
                }
                Rectangle {
                    width: (parent.width - 10) / 2
                    height: 78; radius: 18
                    color: shutdownHit.containsMouse ? (Style.white ? "#f1dce4" : "#68303a") : Style.card
                    border.color: shutdownHit.containsMouse ? Style.accent : "#22f0cbd2"
                    Row {
                        anchors.fill: parent; anchors.margins: 13; spacing: 11
                        Rectangle {
                            width: 40; height: 40; radius: 14
                            anchors.verticalCenter: parent.verticalCenter
                            color: Style.white ? Style.selected : "#602b35"
                            Text { anchors.centerIn: parent; text: "⏻"; color: Style.accent; font.pixelSize: 23 }
                        }
                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 3
                            Text { text: "Shut down"; color: Style.text; font.family: Style.fontFamily; font.bold: true }
                            Text { text: "Power off this computer"; color: Style.muted; font.family: Style.fontFamily; font.pixelSize: 10 }
                        }
                    }
                    MouseArea { id: shutdownHit; anchors.fill: parent; hoverEnabled: true; onClicked: root.request("Shut down") }
                }
            }

            Column {
                visible: !!root.confirming
                width: parent.width
                spacing: 12
                Text {
                    width: parent.width
                    wrapMode: Text.WordWrap
                    text: root.confirming === "Shut down" || root.confirming === "Restart"
                        ? "Save your work first. This will close the current session."
                        : root.confirming === "Suspend" ? "Your session will sleep until you wake the computer."
                        : "Your open applications will be asked to close."
                    color: Style.muted; font.family: Style.fontFamily; font.pixelSize: Style.body
                }
                Row {
                    width: parent.width; spacing: 10
                    Rectangle {
                        width: (parent.width - 10) / 2; height: 46; radius: 15; color: Style.card
                        Text { anchors.centerIn: parent; text: "Cancel"; color: Style.text; font.family: Style.fontFamily }
                        MouseArea { anchors.fill: parent; onClicked: root.confirming = "" }
                    }
                    Rectangle {
                        width: (parent.width - 10) / 2; height: 46; radius: 15; color: Style.accent
                        Text { anchors.centerIn: parent; text: "Confirm " + root.confirming; color: Style.ink; font.family: Style.fontFamily; font.bold: true }
                        MouseArea { anchors.fill: parent; onClicked: root.confirm() }
                    }
                }
            }

            Text {
                visible: !!root.errorMessage
                width: parent.width
                text: root.errorMessage
                color: Style.accent; font.family: Style.fontFamily; font.pixelSize: Style.small
                wrapMode: Text.WordWrap
            }
        }
    }

    Process {
        id: actionProcess
        command: root.command
        onExited: code => {
            if (code === 0) root.dismiss()
            else {
                root.errorMessage = "Action failed. Check that the KDE session service is available."
                root.confirming = ""
            }
        }
    }
}
