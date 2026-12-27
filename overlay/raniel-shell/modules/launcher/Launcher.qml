pragma ComponentBehavior: Bound
import QtQuick
import "../core"
import QtQuick.Shapes
import QtQuick.Dialogs
import Quickshell

Item {
    id: root
    required property Catalog catalog
    property bool instant: Style.reduced
    property bool expanded: false
    property int mode: 0
    property alias query: search.text
    property int selection: 0
    readonly property bool wallpaper: mode === 3
    readonly property int corner: Math.min(Style.corner, Math.floor((height - Style.border) / 2))
    readonly property var matches: wallpaper ? filteredImages : filteredApps
    readonly property var filteredImages: {
        const words = wallpaper ? query.toLowerCase().trim().split(/\s+/) : []
        return catalog.wallpapers.filter(w => words.every(s => w.name.toLowerCase().includes(s)))
    }
    readonly property var filteredApps: {
        const words = query.toLowerCase().trim().split(/\s+/)
        const source = (mode === 0 || wallpaper) ? catalog.apps : (mode === 1 ? catalog.favorites : catalog.recent)
            .map(id => catalog.apps.find(a => a.id === id)).filter(Boolean)
        const results = source.filter(a => {
            const text = [a.name, a.genericName, a.id, ...(a.keywords || [])].join(" ").toLowerCase()
            return words.every(s => text.includes(s))
        })
        const prefix = query.toLowerCase().trim()
        return !prefix ? results : results.sort((a,b) => Number(b.name.toLowerCase().startsWith(prefix)) - Number(a.name.toLowerCase().startsWith(prefix)))
    }
    readonly property var current: matches[selection] ?? null
    readonly property int fullWidth: Math.min(parent.width - 64, wallpaper ? 1040 : 588)
    // Keep the tab bar under a stationary pointer when the gallery widens.
    readonly property int fullHeight: Math.min(parent.height - 44, 484)
    Morph {
        id: morph
        opened: root.expanded
        instant: root.instant
        revealMs: Style.launcherMs
        classicMs: 330
    }
    readonly property int triggerWidth: Math.min(244, parent.width - 64)
    property real categoryWidth: fullWidth
    Behavior on categoryWidth {
        enabled: !root.instant && root.expanded
        NumberAnimation { duration: Style.duration(320); easing.type: Style.switchCurve }
    }
    width: Math.round(triggerWidth + (categoryWidth - triggerWidth) * morph.progress)
    height: Style.border + Math.round((fullHeight - Style.border) * morph.progress)
    anchors.horizontalCenter: parent.horizontalCenter
    anchors.bottom: parent.bottom

    // Give keyboard users time to continue typing after leaving the pointer target.
    Timer { id: typingGrace; interval: 1400; onTriggered: if (!hover.hovered) root.close() }
    FolderDialog {
        id: folderPicker
        title: "Add wallpaper folder"
        onAccepted: {
            root.query = ""
            root.catalog.addWallpaperFolder(selectedFolder)
        }
        onVisibleChanged: if (!visible && root.expanded) typingGrace.restart()
    }
    function close() {
        if (folderPicker.visible) return
        typingGrace.stop()
        wallpaperApply.stop()
        expanded = false
        search.focus = false
        dismiss.stop()
    }
    function choose(index: int) { selectIndex(index, false) }
    function browse(index: int) { selectIndex(index, true) }
    function selectIndex(index: int, previewWallpaper: bool) {
        selection = Math.max(0, Math.min(matches.length - 1, index))
        if (wallpaper && gallery) gallery.seek(selection)
        else if (apps) apps.positionViewAtIndex(selection, ListView.Contain)
        if (previewWallpaper && wallpaper && current) wallpaperApply.restart()
    }
    function activate() {
        if (!current) return
        if (wallpaper) {
            wallpaperApply.stop()
            catalog.setWallpaper(current)
        }
        else {
            catalog.launch(current)
            close()
        }
    }
    // Applying a wallpaper is relatively expensive. Wait for a brief pause in
    // navigation, then apply only the latest highlighted image.
    Timer {
        id: wallpaperApply
        interval: 80
        onTriggered: if (root.expanded && root.wallpaper && root.current)
            root.catalog.setWallpaper(root.current)
    }
    onMatchesChanged: if (expanded) choose(0)
    onModeChanged: {
        query = ""
        if (mode === 3) catalog.scan()
        if (expanded && !instant && mode !== 3 && gallery.opacity === 0) categoryFade.restart()
        search.forceActiveFocus()
    }
    onExpandedChanged: if (expanded) {
        mode = 0
        query = ""
        choose(0)
        search.forceActiveFocus()
    }
    HoverHandler {
        id: hover
        onHoveredChanged: {
            if (hovered) {
                dismiss.stop()
                typingGrace.stop()
                root.expanded = true
            } else if (root.expanded) dismiss.restart()
        }
    }
    Timer { id: dismiss; interval: 380; onTriggered: if (!hover.hovered) root.close() }
    Connections {
        target: root.Window.window
        function onActiveChanged() { if (!root.Window.window.active && root.expanded) root.close() }
    }

    Shape {
        visible: root.height > Style.border
        anchors.fill: parent
        ShapePath {
            fillColor: Style.surface; strokeWidth: -1
            startX: -root.corner; startY: root.height - Style.border
            PathQuad { controlX: 0; controlY: root.height - Style.border; x: 0; y: root.height - Style.border - root.corner }
            PathLine { x: 0; y: root.corner }
            PathQuad { controlX: 0; controlY: 0; x: root.corner; y: 0 }
            PathLine { x: root.width - root.corner; y: 0 }
            PathQuad { controlX: root.width; controlY: 0; x: root.width; y: root.corner }
            PathLine { x: root.width; y: root.height - Style.border - root.corner }
            PathQuad { controlX: root.width; controlY: root.height - Style.border; x: root.width + root.corner; y: root.height - Style.border }
        }
        Rectangle { y: root.height - Style.border; width: root.width; height: Style.border; color: Style.surface }
    }
    Item {
        anchors.fill: parent
        anchors.margins: Style.padding
        clip: true
        visible: root.height > 52
        enabled: root.expanded
        opacity: morph.opacity
        Row {
            width: parent.width
            Repeater {
                model: ["Apps", "Favorites", "Recent", "Wallpapers"]
                Rectangle {
                    id: tab
                    required property int index
                    required property string modelData
                    width: parent.width / 4
                    height: 36; radius: 12
                    Behavior on color { ColorAnimation { duration: Style.duration(Style.microMs) } }
                    color: root.mode === index ? Style.selected : tabHit.containsMouse ? Style.raised : "transparent"
                    Text {
                        font.family: Style.fontFamily
                        anchors.centerIn: parent
                        text: tab.modelData; color: Style.text; font.pixelSize: 13
                    }
                    MouseArea {
                        id: tabHit
                        anchors.fill: parent; hoverEnabled: true
                        onClicked: { root.mode = tab.index; search.forceActiveFocus() }
                    }
                }
            }
        }
        Text {
            font.family: Style.fontFamily
            anchors.centerIn: parent
            visible: !root.matches.length
            color: Style.muted
            text: root.query ? "No matches" : ["No applications", "Star an app to pin it here", "No recent launches", "No wallpapers found"][root.mode]
        }
        ListView {
            id: apps
            NumberAnimation {
                id: categoryFade
                target: apps.contentItem
                property: "opacity"; from: 0.18; to: 1
                duration: Style.duration(Style.fadeMs)
            }
            y: 45; width: parent.width; height: Math.max(0, parent.height - 104)
            clip: true
            opacity: root.wallpaper ? 0 : 1
            visible: opacity > 0
            enabled: !root.wallpaper
            Behavior on opacity { enabled: !root.instant; NumberAnimation { duration: Style.duration(Style.fadeMs) } }
            model: visible ? root.filteredApps : []
            currentIndex: root.selection
            delegate: Rectangle {
                id: row
                required property int index
                required property var modelData
                width: apps.width; height: 56; radius: 13
                color: root.selection === index ? Style.raised : appHit.containsMouse ? Style.card : "transparent"
                Image {
                    id: icon
                    visible: status === Image.Ready
                    x: 12; anchors.verticalCenter: parent.verticalCenter
                    width: 32; height: 32; sourceSize: Qt.size(32, 32)
                    source: row.modelData.icon ? Quickshell.iconPath(row.modelData.icon, "application-x-executable") : ""
                }
                Text {
                    font.family: Style.fontFamily
                    visible: !icon.visible
                    x: 20; anchors.verticalCenter: parent.verticalCenter
                    text: row.modelData.name.charAt(0); color: Style.accent; font.pixelSize: 19
                }
                Column {
                    x: 58; width: parent.width - 116; spacing: 3
                    anchors.verticalCenter: parent.verticalCenter
                    Text {
                        font.family: Style.fontFamily
                        width: parent.width; elide: Text.ElideRight; textFormat: Text.PlainText
                        text: row.modelData.name; color: Style.text; font { pixelSize: 15; bold: true }
                    }
                    Text {
                        font.family: Style.fontFamily
                        width: parent.width; elide: Text.ElideRight; textFormat: Text.PlainText
                        text: row.modelData.genericName || row.modelData.comment || row.modelData.id
                        color: Style.muted; font.pixelSize: Style.small
                    }
                }
                MouseArea {
                    id: appHit
                    anchors.fill: parent; anchors.rightMargin: 48; hoverEnabled: true
                    onClicked: { root.selection = row.index; root.activate() }
                }
                Text {
                    font.family: Style.fontFamily
                    anchors.right: parent.right; width: 48; height: parent.height
                    horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                    text: root.catalog.favorites.includes(row.modelData.id) ? "★" : "☆"
                    font.pixelSize: 22; color: Style.accent
                    MouseArea { anchors.fill: parent; onClicked: root.catalog.favorite(row.modelData.id) }
                }
            }
        }
        ListView {
            id: gallery
            objectName: "wallpaperGallery"
            readonly property real cardWidth: Math.min(454, Math.max(0, width - 4))
            // One continuous position in thumbnail units, independent of frame rate.
            property real targetIndex: 0
            property real position: 0
            readonly property real inset: Math.max(0, (width - cardWidth) / 2)
            leftMargin: inset
            rightMargin: inset
            interactive: false
            currentIndex: -1
            cacheBuffer: 1400
            contentX: position * (cardWidth + spacing) - inset
            function seek(index: real) {
                snap.stop()
                targetIndex = index
                if (root.instant || !visible || !root.matches.length) position = index
            }
            FrameAnimation {
                running: gallery.visible && gallery.position !== gallery.targetIndex
                onTriggered: {
                    const gap = gallery.targetIndex - gallery.position
                    // Retarget immediately, without restarting a separate easing curve per key.
                    const dt = Math.min(0.05, frameTime || 1 / 60)
                    gallery.position = Math.abs(gap) < 0.001 || root.instant
                        ? gallery.targetIndex : gallery.position + gap * (1 - Math.exp(-dt / 0.032))
                }
            }
            opacity: root.wallpaper ? 1 : 0
            visible: opacity > 0
            enabled: root.wallpaper
            Behavior on opacity { enabled: !root.instant; NumberAnimation { duration: Style.duration(Style.fadeMs) } }
            orientation: ListView.Horizontal
            y: 46; width: parent.width; height: Math.max(0, parent.height - 110)
            clip: true; spacing: Style.gap
            model: visible ? root.filteredImages : []
            WheelHandler {
                target: null
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                onWheel: event => {
                    event.accepted = true
                    gallery.step(event.angleDelta.y, event.pixelDelta.y)
                }
            }
            WheelHandler {
                target: null
                orientation: Qt.Horizontal
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                onWheel: event => {
                    event.accepted = true
                    if (!event.angleDelta.y && !event.pixelDelta.y)
                        gallery.step(event.angleDelta.x, event.pixelDelta.x)
                }
            }
            function step(angle: real, pixels: real) {
                const delta = pixels ? pixels / 180 : angle / 120
                if (!delta) return
                const next = Math.max(0, Math.min(count - 1, targetIndex - delta))
                root.selection = Math.round(next)
                seek(root.instant ? root.selection : next)
                wallpaperApply.restart()
                if (next !== root.selection) snap.restart()
            }
            Timer { id: snap; interval: 100; onTriggered: gallery.seek(root.selection) }
            delegate: Item {
                id: tile
                required property int index
                required property var modelData
                width: gallery.cardWidth; height: gallery.height
                scale: 1 - 0.07 * Math.min(1, Math.abs(gallery.position - index))
                Image {
                    anchors.fill: parent; anchors.bottomMargin: 30
                    sourceSize: Qt.size(680, 450)
                    fillMode: Image.PreserveAspectCrop; clip: true; asynchronous: true
                    source: tile.modelData.preview || ""
                }
                Text {
                    font.family: Style.fontFamily
                    anchors.bottom: parent.bottom; width: parent.width
                    horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; textFormat: Text.PlainText
                    text: tile.modelData.name; color: root.selection === tile.index ? Style.accent : Style.muted
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        search.forceActiveFocus()
                        root.choose(tile.index)
                        root.catalog.setWallpaper(tile.modelData)
                    }
                }
            }
        }
        Rectangle {
            anchors.bottom: parent.bottom
            width: parent.width; height: 46; radius: 16; color: Style.card
            Text {
                font.family: Style.fontFamily
                x: 16; anchors.verticalCenter: parent.verticalCenter; color: Style.muted
                visible: !search.text
                text: root.wallpaper ? "Filter wallpapers" : "Search applications"
            }
            TextInput {
                id: search
                x: 16; width: parent.width - (root.wallpaper ? 320 : 72)
                anchors.verticalCenter: parent.verticalCenter
                color: Style.text; font.pixelSize: 15; clip: true; selectByMouse: true
                Keys.priority: Keys.BeforeItem
                Keys.onPressed: event => {
                    if (!root.expanded) return
                    if (!hover.hovered) { dismiss.stop(); typingGrace.restart() }
                    event.accepted = true
                    if (event.key === Qt.Key_Escape) root.close()
                    else if (event.key === Qt.Key_Down || event.key === Qt.Key_Right) {
                        if (root.wallpaper) root.browse(root.selection + 1)
                        else root.choose(root.selection + 1)
                    }
                    else if (event.key === Qt.Key_Up || event.key === Qt.Key_Left) {
                        if (root.wallpaper) root.browse(root.selection - 1)
                        else root.choose(root.selection - 1)
                    }
                    else if (event.key === Qt.Key_Enter || event.key === Qt.Key_Return) {
                        if (!root.wallpaper && !event.isAutoRepeat) root.activate()
                    }
                    else if (event.key === Qt.Key_Tab) root.mode = (root.mode + 1) % 4
                    else event.accepted = false
                }
            }
            Rectangle {
                visible: root.wallpaper
                anchors.right: parent.right
                anchors.rightMargin: 190
                anchors.verticalCenter: parent.verticalCenter
                width: 106; height: 32; radius: 10
                color: folderHit.containsMouse ? Style.selected : Style.raised
                Text {
                    anchors.centerIn: parent
                    font.family: Style.fontFamily
                    font.pixelSize: 13
                    color: Style.text
                    text: "+ Add folder"
                }
                MouseArea {
                    id: folderHit
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: {
                        wallpaperApply.stop()
                        folderPicker.open()
                    }
                }
            }
            Text {
                font.family: Style.fontFamily
                anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter
                color: Style.accent; text: root.wallpaper ? (root.catalog.message || "Apply wallpaper") : "×"
                font.pixelSize: root.wallpaper ? 13 : 22
                MouseArea {
                    anchors.fill: parent; anchors.margins: -8
                    enabled: !root.wallpaper || (!!root.current && !root.catalog.message)
                    onClicked: if (root.wallpaper) root.activate(); else root.close()
                }
            }
        }
    }
}
