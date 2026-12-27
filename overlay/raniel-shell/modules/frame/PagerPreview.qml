pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import "../core"

Item {
    id: root
    required property int railWidth
    required property Workspaces workspaces
    property bool instant: Style.reduced
    property int desktop: 0
    property var app: null
    property real anchorY: 60
    property bool railHovered: false
    readonly property bool inside: railHovered || cardHover.hovered
    readonly property bool expanded: (app !== null || desktop > 0) && (railHovered || cardHover.hovered || keepOpen.running)
    readonly property var items: app ? [app] : desktop > 0 ? workspaces.windowsForDesktop(desktop) : []
    readonly property var visibleItems: app ? items : items.filter(w => !w.minimized)
    property string rowWindowId: ""
    property string hoveredWindowId: ""
    readonly property int panelWidth: Math.min(316, Math.max(220, parent.width - railWidth - 20))
    readonly property int headerHeight: 38
    readonly property int previewHeight: app ? 174 : 146
    readonly property int rowHeight: 54
    readonly property int targetHeight: items.length
        ? Math.min(parent.height - 40, headerHeight + previewHeight + 38 + Math.min(items.length, 5) * (rowHeight + 6) - 6)
        : headerHeight + previewHeight + 54
    readonly property int radius: Math.min(Style.corner, Math.floor(width / 2))

    Morph { id: morph; opened: root.expanded; instant: root.instant; revealMs: Style.sidebarMs; classicMs: 260 }
    x: railWidth
    y: Math.max(16, Math.min(parent.height - targetHeight - 16, Math.round(anchorY - 26)))
    width: Math.round(panelWidth * morph.progress)
    height: targetHeight
    Behavior on height {
        enabled: !root.instant && root.expanded
        NumberAnimation { duration: Style.duration(Style.fadeMs); easing.type: Style.switchCurve }
    }
    Behavior on y {
        enabled: !root.instant && root.expanded
        NumberAnimation { duration: Style.duration(Style.fadeMs); easing.type: Style.switchCurve }
    }

    function showApp(entry, centerY: real) {
        keepOpen.stop()
        desktop = 0
        rowWindowId = ""
        hoveredWindowId = ""
        app = entry
        anchorY = centerY
        railHovered = true
    }
    function show(number: int, centerY: real) {
        app = null
        rowWindowId = ""
        keepOpen.stop()
        if (!Style.dynamicAccent) Style.refreshWallpaperPath()
        if (number !== desktop) {
            desktop = number
            workspaces.refreshWindows()
        } else if (!railHovered) {
            workspaces.refreshWindows()
        }
        anchorY = centerY
        railHovered = true
    }
    function leaveRail() {
        railHovered = false
        keepOpen.restart()
    }
    function closeNow() {
        keepOpen.stop()
        railHovered = false
        hoveredWindowId = ""
        desktop = 0
        app = null
        rowWindowId = ""
    }

    Timer {
        id: keepOpen
        interval: 220
        onTriggered: if (!root.inside) root.closeNow()
    }
    HoverHandler {
        id: cardHover
        onHoveredChanged: {
            if (hovered) keepOpen.stop()
            else if (!root.railHovered) keepOpen.restart()
        }
    }

    EdgeSurface {
        anchors.fill: parent
        radius: root.radius
        visible: root.width > 0
    }

    Item {
        anchors.fill: parent
        clip: true
        visible: root.width > 0
        opacity: morph.opacity
        enabled: root.expanded

        Column {
            x: 14
            y: 14
            width: root.panelWidth - 28
            height: parent.height - 28
            spacing: 10

            Row {
                width: parent.width
                height: 24
                spacing: 8
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.app ? "Window preview" : "Desktop " + root.desktop
                    color: Style.text
                    font { family: Style.fontFamily; pixelSize: Style.heading; bold: true }
                }
                Rectangle {
                    visible: !root.app && root.desktop === root.workspaces.current
                    anchors.verticalCenter: parent.verticalCenter
                    width: currentLabel.implicitWidth + 14
                    height: 20
                    radius: 10
                    color: Style.selected
                    Text {
                        id: currentLabel
                        anchors.centerIn: parent
                        text: "Current"
                        color: Style.accent
                        font { family: Style.fontFamily; pixelSize: 10; bold: true }
                    }
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: !root.app && root.items.length > 0
                    text: root.items.length + (root.items.length === 1 ? " window" : " windows")
                    color: Style.muted
                    font { family: Style.fontFamily; pixelSize: 11 }
                }
            }

            Rectangle {
                id: miniDesktop
                width: parent.width
                height: root.previewHeight
                radius: Math.min(Style.radius, 14)
                color: Style.surface
                border.width: 1
                border.color: root.desktop === root.workspaces.current ? Qt.rgba(Style.accent.r, Style.accent.g, Style.accent.b, 0.55) : Style.raised
                clip: true

                Image {
                    id: wallBackdrop
                    anchors.fill: parent
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: true
                    sourceSize: Qt.size(320, 180)
                    visible: status === Image.Ready
                    opacity: Style.white ? 0.35 : 0.48
                    source: Style.wallpaperUrl
                }

                Rectangle {
                    anchors.fill: parent
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: Qt.rgba(Style.accent.r, Style.accent.g, Style.accent.b, wallBackdrop.visible ? 0.16 : 0.14) }
                        GradientStop { position: 1.0; color: Qt.rgba(Style.surface.r, Style.surface.g, Style.surface.b, wallBackdrop.visible ? 0.68 : 0.95) }
                    }
                }

                // Miniature rail hint to echo the actual screen layout.
                Rectangle {
                    x: 4; y: 4
                    width: 6
                    height: parent.height - 8
                    radius: 3
                    color: Qt.rgba(Style.accent.r, Style.accent.g, Style.accent.b, 0.35)
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (root.app) root.workspaces.focusWindow(root.app.id)
                        else root.workspaces.activate(root.desktop)
                        root.closeNow()
                    }
                }

                Item {
                    id: canvasArea
                    anchors.fill: parent
                    anchors.leftMargin: 14
                    anchors.rightMargin: 6
                    anchors.topMargin: 6
                    anchors.bottomMargin: 6

                    Text {
                        anchors.centerIn: parent
                        visible: !root.visibleItems.length
                        text: root.workspaces.windowsLoaded
                            ? (root.items.length ? "All windows minimized" : "Empty desktop · click to switch")
                            : "Loading preview…"
                        color: Style.muted
                        font { family: Style.fontFamily; pixelSize: 11 }
                    }

                    Repeater {
                        model: root.visibleItems
                        delegate: Rectangle {
                            id: miniWin
                            required property var modelData
                            required property int index
                            readonly property int total: Math.max(1, root.visibleItems.length)
                            readonly property int cols: Math.ceil(Math.sqrt(total))
                            readonly property int rows: Math.ceil(total / cols)
                            readonly property int col: index % cols
                            readonly property int row: Math.floor(index / cols)
                            readonly property var r: modelData.rect
                            readonly property bool enlarged: !!root.app || root.rowWindowId === modelData.id
                            readonly property bool hasRect: !!r && r.w > 0 && r.h > 0
                            readonly property bool isHovered: root.hoveredWindowId === modelData.id || miniHit.containsMouse
                            readonly property string entryId: modelData.desktopFile || modelData.cls || ""
                            readonly property var entry: entryId ? DesktopEntries.byId(entryId) : null
                            readonly property string iconName: entry?.icon || entryId
                            readonly property string appLabel: entry?.name || modelData.cls || "App"

                            z: enlarged ? 1000 : isHovered ? 20 : (modelData.active ? 10 : index)
                            x: enlarged ? 0 : hasRect ? Math.round(r.x * canvasArea.width) : Math.round((col / cols) * canvasArea.width + 2)
                            y: enlarged ? 0 : hasRect ? Math.round(r.y * canvasArea.height) : Math.round((row / rows) * canvasArea.height + 2)
                            width: enlarged ? canvasArea.width : Math.max(24, hasRect ? Math.round(r.w * canvasArea.width) : Math.round(canvasArea.width / cols - 4))
                            height: enlarged ? canvasArea.height : Math.max(20, hasRect ? Math.round(r.h * canvasArea.height) : Math.round(canvasArea.height / rows - 4))
                            radius: 6
                            color: isHovered ? Style.raised : (modelData.active ? Style.selected : Style.card)
                            border.width: (isHovered || modelData.active) ? 1.5 : 1
                            border.color: (isHovered || modelData.active) ? Style.accent : Qt.rgba(Style.muted.r, Style.muted.g, Style.muted.b, 0.35)
                            Behavior on color { ColorAnimation { duration: Style.duration(Style.microMs) } }
                            Behavior on border.color { ColorAnimation { duration: Style.duration(Style.microMs) } }

                            Rectangle {
                                visible: !streamLoader.item?.ready
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.top: parent.top
                                height: Math.min(8, parent.height * 0.25)
                                radius: 5
                                color: (miniWin.isHovered || miniWin.modelData.active)
                                    ? Qt.rgba(Style.accent.r, Style.accent.g, Style.accent.b, 0.45)
                                    : Qt.rgba(Style.muted.r, Style.muted.g, Style.muted.b, 0.2)
                            }

                            Image {
                                id: miniIcon
                                anchors.centerIn: parent
                                anchors.verticalCenterOffset: 2
                                width: Math.max(12, Math.min(20, miniWin.height - 14))
                                height: width
                                sourceSize: Qt.size(32, 32)
                                asynchronous: true
                                visible: !streamLoader.item?.ready && status === Image.Ready && miniWin.width >= 26 && miniWin.height >= 24
                                source: miniWin.iconName ? Quickshell.iconPath(miniWin.iconName, "application-x-executable") : ""
                            }
                            Text {
                                anchors.centerIn: parent
                                anchors.verticalCenterOffset: 2
                                visible: !streamLoader.item?.ready && !miniIcon.visible
                                text: miniWin.appLabel.charAt(0).toUpperCase()
                                color: Style.accent
                                font { family: Style.fontFamily; pixelSize: 10; bold: true }
                            }

                            Loader {
                                id: streamLoader
                                anchors.fill: parent
                                anchors.margins: 2
                                active: root.expanded && (miniWin.enlarged || (!root.rowWindowId && miniWin.index < 8))
                                sourceComponent: WindowStream { windowId: miniWin.modelData.id }
                            }
                            MouseArea {
                                id: miniHit
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onContainsMouseChanged: {
                                    if (containsMouse) root.hoveredWindowId = miniWin.modelData.id
                                    else if (root.hoveredWindowId === miniWin.modelData.id) root.hoveredWindowId = ""
                                }
                                onClicked: {
                                    root.workspaces.focusWindow(miniWin.modelData.id)
                                    root.closeNow()
                                }
                            }
                        }
                    }
                }
            }

            ListView {
                id: winList
                visible: root.items.length > 0
                width: parent.width
                height: Math.max(0, parent.height - 34 - root.previewHeight - 10)
                clip: true
                spacing: 6
                model: root.items
                delegate: Rectangle {
                    id: row
                    required property var modelData
                    readonly property string entryId: modelData.desktopFile || modelData.cls || ""
                    readonly property var entry: entryId ? DesktopEntries.byId(entryId) : null
                    readonly property string iconName: entry?.icon || entryId
                    readonly property string appLabel: entry?.name || modelData.cls || "Application"
                    readonly property bool isHighlighted: rowHit.containsMouse || root.hoveredWindowId === modelData.id
                    width: winList.width
                    height: root.rowHeight
                    radius: 13
                    color: isHighlighted ? Style.raised : (modelData.active ? Style.selected : Style.card)
                    border.width: (isHighlighted || modelData.active) ? 1 : 0
                    border.color: (isHighlighted || modelData.active) ? Style.accent : "transparent"
                    Behavior on color { ColorAnimation { duration: Style.duration(Style.microMs) } }

                    Row {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 10

                        Rectangle {
                            width: 32; height: 32; radius: 9
                            anchors.verticalCenter: parent.verticalCenter
                            color: Style.shadow
                            Image {
                                id: winIcon
                                anchors.centerIn: parent
                                width: 24; height: 24
                                sourceSize: Qt.size(48, 48)
                                asynchronous: true
                                visible: status === Image.Ready
                                source: row.iconName ? Quickshell.iconPath(row.iconName, "application-x-executable") : ""
                            }
                            Text {
                                anchors.centerIn: parent
                                visible: !winIcon.visible
                                text: row.appLabel.charAt(0).toUpperCase()
                                color: Style.accent
                                font { family: Style.fontFamily; pixelSize: 15; bold: true }
                            }
                        }

                        Column {
                            width: parent.width - 42
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 2
                            Text {
                                width: parent.width
                                elide: Text.ElideRight
                                textFormat: Text.PlainText
                                text: row.modelData.title || row.appLabel
                                color: row.modelData.minimized ? Style.muted : Style.text
                                font { family: Style.fontFamily; pixelSize: Style.small; bold: true }
                            }
                            Text {
                                width: parent.width
                                elide: Text.ElideRight
                                textFormat: Text.PlainText
                                text: row.appLabel + (row.modelData.active ? "  ·  Active" : row.modelData.minimized ? "  ·  Minimized" : "")
                                color: row.modelData.active ? Style.accent : Style.muted
                                font { family: Style.fontFamily; pixelSize: 11 }
                            }
                        }
                    }

                    MouseArea {
                        id: rowHit
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onContainsMouseChanged: {
                            if (containsMouse && !row.modelData.minimized) root.rowWindowId = row.modelData.id
                            else if (root.rowWindowId === row.modelData.id) root.rowWindowId = ""
                            if (containsMouse) root.hoveredWindowId = row.modelData.id
                            else if (root.hoveredWindowId === row.modelData.id) root.hoveredWindowId = ""
                        }
                        onClicked: {
                            root.workspaces.focusWindow(row.modelData.id)
                            root.closeNow()
                        }
                    }
                }
            }
        }
    }
}
