pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls as C
import "../core"

FocusScope {
    id: panel
    required property HubStore store
    property bool opened: false
    property bool pinned: false
    property bool task: false
    property string view: "All"
    property string category: "All"
    property Item oldFocus: null
    property bool suppressed: false
    readonly property bool editing: !!editor.record
    readonly property bool occupied: opened || morph.progress > 0
    // Leave the right-hand notification edge free, including the collapsed trigger.
    property int leftClearance: 64
    readonly property int rightInset: Math.min(72, Math.max(0, Math.floor(parent.width * 0.08)))
    readonly property int radius: Math.min(Style.corner, Math.floor(Math.min(width, height) / 2))
    readonly property int fullWidth: Math.max(0, Math.min(store.prefs.panelWidth,
        parent.width - anchors.rightMargin - leftClearance))
    readonly property int fullHeight: Math.min(572, parent.height - 18)
    readonly property int edge: Math.min(96, fullWidth)
    readonly property bool revealed: hover.hovered && !suppressed
    // Keep the edge hit area active while the surface itself is invisible at rest.
    readonly property real revealAmount: Math.min(1, Math.max(peek.progress, morph.progress))
    anchors.right: parent.right
    anchors.rightMargin: panel.rightInset
    z: 45
    visible: store.prefs.available
    width: visible ? Math.round(edge + (Math.min(164, fullWidth) - edge) * peek.progress +
            (fullWidth - Math.min(164, fullWidth)) * Math.min(1, morph.progress)) : 0
    height: visible ? Math.round(Style.border + (38 - Style.border) * peek.progress +
            (fullHeight - 38) * Math.min(1, morph.progress)) : 0
    clip: true
    Morph { id: peek; opened: panel.revealed || panel.opened; revealMs: Style.microMs }
    Morph { id: morph; opened: panel.opened; revealMs: Style.expandMs }
    function open() {
        if (!visible || !enabled || opened) return
        oldFocus = Window.window?.activeFocusItem ?? null
        if (store.activePanel && store.activePanel !== panel && !store.activePanel.pinned) store.activePanel.close()
        store.activePanel = panel
        opened = true
        forceActiveFocus()
    }
    function close() {
        if (editing) editor.finish()
        pinned = false
        if (store.activePanel === panel) store.activePanel = null
        opened = false
        suppressed = hover.hovered
        if (oldFocus?.visible && oldFocus.enabled) oldFocus.forceActiveFocus()
        oldFocus = null
    }
    function toggle() { if (opened) close(); else open() }
    onEnabledChanged: if (!enabled && opened) close()
    onVisibleChanged: if (!visible && opened) close()
    Keys.onEscapePressed: event => { close(); event.accepted = true }
    Connections {
        target: panel.store
        function onImported() { search.clear(); panel.category = "All"; panel.view = "All" }
    }
    HoverHandler {
        id: hover
        onHoveredChanged: {
            if (hovered) {
                dismiss.stop()
                if (panel.store.prefs.hoverOpen && !panel.suppressed) activation.restart()
            } else {
                activation.stop()
                panel.suppressed = false
                dismiss.restart()
            }
        }
    }
    Timer { id: activation; interval: 190; onTriggered: if (hover.hovered && !panel.suppressed) panel.open() }
    Timer {
        id: dismiss; interval: 420
        onTriggered: if (!hover.hovered && !panel.pinned && !panel.editing && !search.activeFocus && !quick.activeFocus && panel.opened) panel.close()
    }
    Rectangle {
        objectName: "hubSurface"
        anchors.fill: parent; radius: panel.radius
        topLeftRadius: 0; topRightRadius: 0
        bottomLeftRadius: panel.radius; bottomRightRadius: panel.radius
        color: Style.surface
        border.color: Style.edgeLine
        opacity: panel.revealAmount
        visible: opacity > 0
    }
    Chip {
        objectName: "hubPeek"
        width: parent.width; height: 38
        visible: !panel.opened && peek.progress > 0.1
        opacity: Math.min(1, peek.progress)
        background: Rectangle { color: Style.card; bottomLeftRadius: panel.radius; bottomRightRadius: panel.radius }
        text: "Notes  /  Tasks" + (panel.store.prefs.counter ? "   " + panel.store.pending : "")
        onClicked: panel.open()
    }
    TapHandler { enabled: !panel.opened; onTapped: panel.open() }
    Column {
        x: 14; y: 13; spacing: 9
        width: panel.fullWidth - 28
        height: panel.fullHeight - 26
        visible: panel.opened || morph.progress > 0
        enabled: panel.opened
        opacity: morph.opacity
        Row {
            spacing: 6
            Caption {
                width: parent.parent.width - pin.width - exitButton.width - 12
                height: 32; verticalAlignment: Text.AlignVCenter
                text: "Productivity Hub"
                font { pixelSize: 17; bold: true }
                color: Style.text
            }
            Chip { id: pin; text: panel.pinned ? "Unpin" : "Pin"; selected: panel.pinned; onClicked: panel.pinned = !panel.pinned }
            Chip { id: exitButton; text: "×"; implicitWidth: 32; Accessible.name: "Close hub"; onClicked: panel.close() }
        }
        Caption {
            id: status
            width: parent.width
            visible: text.length > 0
            text: panel.store.message
            color: panel.store.failed ? Style.accent : Style.muted
        }
        HubEditor {
            id: editor; store: panel.store
            width: parent.width; height: parent.height - 41 - (status.visible ? status.height + 9 : 0)
            visible: panel.editing
            onReturned: {
                panel.task = task
                panel.view = "All"; panel.category = "All"; search.clear()
                panel.forceActiveFocus()
            }
        }
        Column {
            width: parent.width; height: editor.height
            spacing: 8
            visible: !panel.editing
            enabled: panel.store.ready && !panel.store.importing
            Row {
                width: parent.width; spacing: 6
                Chip { width: (parent.width - 6) / 2; text: "Notes"; selected: !panel.task; onClicked: panel.task = false }
                Chip {
                    width: (parent.width - 6) / 2
                    text: "Tasks" + (panel.store.prefs.counter ? "   " + panel.store.pending : "")
                    selected: panel.task; onClicked: panel.task = true
                }
            }
            Field {
                id: search; objectName: "hubSearch"; width: parent.width
                placeholderText: panel.task ? "Search tasks" : "Search notes"
            }
            Choices {
                width: parent.width
                options: ["All", ...panel.store.categories]; current: panel.category
                onPicked: value => panel.category = value
            }
            Choices {
                visible: panel.task; width: parent.width
                options: ["Today", "Upcoming", "All", "Completed"]; current: panel.view
                onPicked: value => panel.view = value
            }
            Row {
                visible: panel.task; width: parent.width; spacing: 12
                Caption { id: progressLabel; text: panel.store.done + " done today  ·  " + panel.store.remaining + " due" }
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - progressLabel.width - 12; height: 5; radius: 3; color: Style.raised
                    Rectangle {
                        width: parent.width * panel.store.done / Math.max(1, panel.store.done + panel.store.remaining)
                        height: 5; radius: 3; color: Style.accent
                        Behavior on width { NumberAnimation { duration: Style.duration(180) } }
                    }
                }
            }
            Row {
                width: parent.width; spacing: 6
                Field {
                    id: quick; objectName: "hubQuick"; visible: panel.task
                    width: parent.width - create.width - 6
                    placeholderText: "Quick task  ·  Enter"
                    onAccepted: if (text.trim()) create.createEntry()
                }
                Chip {
                    id: create; objectName: "hubCreate"
                    text: panel.task ? (quick.text.trim() ? "+ Add" : "+ Task") : "+ New note"
                    primary: true
                    width: panel.task ? 78 : parent.width
                    height: 38
                    function createEntry() {
                        const entry = panel.store.blank(panel.task)
                        if (panel.category !== "All") entry.category = panel.category
                        if (panel.task && panel.view === "Today") entry.due = panel.store.today
                        if (panel.task && quick.text.trim()) {
                            entry.title = quick.text.trim()
                            panel.store.put(true, entry)
                            quick.clear(); search.clear()
                            if (panel.view !== "Today") panel.view = "All"
                        } else editor.start(panel.task, entry)
                    }
                    onClicked: createEntry()
                }
            }
            ListView {
                id: list; width: parent.width; height: Math.max(0, parent.height - y)
                clip: true; spacing: 7; boundsBehavior: Flickable.StopAtBounds
                C.ScrollBar.vertical: C.ScrollBar {}
                model: {
                    const query = search.text.trim().toLowerCase()
                    const results = (panel.task ? panel.store.records.tasks : panel.store.records.notes).filter(item => {
                        if (panel.category !== "All" && item.category !== panel.category) return false
                        if (query && !(item.title + " " + item.body).toLowerCase().includes(query)) return false
                        if (!panel.task) return true
                        if (panel.view === "Completed") return !!item.completed
                        if (item.completed) return false
                        if (panel.view === "Today") return !!item.due && item.due <= panel.store.today
                        if (panel.view === "Upcoming") return item.due > panel.store.today
                        return true
                    })
                    return panel.task ? results.sort((a,b) => (a.due || "z").localeCompare(b.due || "z"))
                                      : results.sort((a,b) => Number(b.pinned) - Number(a.pinned))
                }
                Caption {
                    anchors.centerIn: parent; width: parent.width
                    horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap
                    visible: list.count === 0
                    text: search.text || panel.category !== "All" ? "No matches. Clear search or choose All."
                        : panel.task ? "No tasks here. Type above or select + Task." : "Start with + New note."
                }
                delegate: Rectangle {
                    id: row
                    required property var modelData
                    width: list.width; height: 66; radius: Style.radius
                    color: hit.containsMouse ? Style.raised : Style.card
                    border.color: Style.edgeLine
                    MouseArea {
                        id: hit; anchors.fill: parent; hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: editor.start(panel.task, row.modelData)
                    }
                    Column {
                        x: 12; y: 11; width: parent.width - action.width - 30; spacing: 6
                        Caption {
                            width: parent.width; font { pixelSize: Style.body; bold: true }
                            text: row.modelData.title || row.modelData.body.split("\n")[0] || "Untitled"
                            color: Style.text; font.strikeout: !!row.modelData.completed
                        }
                        Caption {
                            width: parent.width
                            text: row.modelData.category + "   ·   " + (panel.task
                                ? row.modelData.priority + (row.modelData.due ? "   " + row.modelData.due : "") + (row.modelData.reminder ? "   ◷" : "")
                                : row.modelData.body.replace(/\s+/g," ").slice(0,90) || "Note")
                            color: row.modelData.priority === "High" || row.modelData.pinned ? Style.accent : Style.muted
                        }
                    }
                    Chip {
                        id: action; anchors.right: parent.right; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter
                        text: panel.task ? (row.modelData.completed ? "Restore" : "Done") : (row.modelData.pinned ? "Unpin" : "Pin")
                        selected: !!row.modelData.pinned
                        onClicked: {
                            const id = row.modelData.id
                            const task = panel.task
                            if (panel.store.editor?.record?.id === id) panel.store.editor.finish()
                            const current = (task ? panel.store.records.tasks : panel.store.records.notes).find(t => t.id === id)
                            if (!current) return
                            const entry = Object.assign({}, current)
                            if (task) entry.completed = entry.completed ? "" : panel.store.today
                            else entry.pinned = !entry.pinned
                            panel.store.put(task, entry)
                        }
                    }
                }
            }
        }
    }
}
