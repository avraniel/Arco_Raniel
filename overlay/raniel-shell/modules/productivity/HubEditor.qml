pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls as C
import "../core"

Flickable {
    id: edit
    required property HubStore store
    property var record: null
    property bool task: false
    property bool preview: false
    property bool deleting: false
    property bool dirty: false
    readonly property bool valid: !task || (validDate(due.text, false) && validDate(alarm.text, true))
    signal returned()
    clip: true
    contentWidth: width
    contentHeight: form.height + 12
    boundsBehavior: Flickable.StopAtBounds
    C.ScrollBar.vertical: C.ScrollBar {}
    function validDate(value, time) {
        if (!value) return true
        const format = time ? "yyyy-MM-dd HH:mm" : "yyyy-MM-dd"
        const parsed = Date.fromLocaleString(Qt.locale("C"), time ? value : value + " 00:00", "yyyy-MM-dd HH:mm")
        return !isNaN(parsed.getTime()) && Qt.formatDateTime(parsed, format) === value
    }
    function start(isTask, entry) {
        if (store.editor && store.editor !== edit) {
            store.editor.finish()
            const latest = (isTask ? store.records.tasks : store.records.notes).find(t => t.id === entry.id)
            if (latest) entry = latest
        }
        task = isTask
        record = Object.assign({}, entry)
        store.editor = edit
        title.text = entry.title
        body.text = entry.body
        due.text = entry.due || ""
        alarm.text = entry.reminder || ""
        preview = deleting = dirty = false
        contentY = 0
        title.forceActiveFocus()
    }
    function change(patch) {
        record = Object.assign({}, record, patch)
        queue()
    }
    function queue() {
        dirty = true
        autoSave.restart()
    }
    function save() {
        autoSave.stop()
        if (!record || !dirty) return
        const item = Object.assign({}, record, {title: title.text, body: body.text})
        if (task && valid) {
            item.due = due.text
            item.reminder = alarm.text
            const previous = store.records.tasks.find(t => t.id === item.id)
            item.sent = previous?.reminder === item.reminder ? previous.sent : ""
        }
        if (task && !valid) {
            const saved = store.records.tasks.find(t => t.id === item.id)
            if (saved) item.sent = saved.sent
        }
        store.put(task, item)
        record = item
        dirty = false
    }
    function finish() {
        save()
        if (store.editor === edit) store.editor = null
        record = null
        returned()
    }
    Component.onDestruction: if (record && store) finish()
    Timer { id: autoSave; interval: 300; onTriggered: edit.save() }
    // Render a local Markdown subset. Never pass user HTML or image URLs to Qt.
    function markdown(raw) {
        return raw.split("\n").map(line => {
            let s = line.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;")
            s = s.replace(/\*\*([^*]+)\*\*/g, "<b>$1</b>").replace(/\*([^*]+)\*/g, "<i>$1</i>")
                 .replace(/`([^`]+)`/g, "<code>$1</code>").replace(/^[-*] /, "• ")
            return s.replace(/^#{1,3} (.*)/, "<big><b>$1</b></big>")
        }).join("<br>")
    }
    Column {
        id: form
        width: edit.width
        spacing: 9
        Row {
            spacing: 6
            Chip { text: "‹ Back"; onClicked: edit.finish() }
            Chip {
                visible: !edit.task; text: edit.record?.pinned ? "Unpin" : "Pin"
                selected: !!edit.record?.pinned
                onClicked: edit.change({pinned: !edit.record.pinned})
            }
            Chip { visible: !edit.task; text: edit.preview ? "Edit" : "Preview"; onClicked: edit.preview = !edit.preview }
            Chip { text: edit.deleting ? "Cancel" : "Delete"; onClicked: edit.deleting = !edit.deleting }
        }
        Chip {
            visible: edit.deleting
            text: "Confirm permanent deletion"
            width: parent.width; primary: true
            onClicked: {
                edit.dirty = false
                edit.store.put(edit.task, edit.record, true)
                edit.finish()
            }
        }
        Field {
            id: title; objectName: "hubTitle"
            width: parent.width
            placeholderText: edit.task ? "Task title" : "Note title"
            onTextEdited: edit.queue()
            onAccepted: body.forceActiveFocus()
        }
        Choices {
            width: parent.width; options: edit.store.categories
            current: edit.record?.category ?? ""
            onPicked: value => edit.change({category: value})
        }
        Choices {
            visible: edit.task
            width: parent.width; options: ["High", "Medium", "Low"]
            current: edit.record?.priority ?? ""
            onPicked: value => edit.change({priority: value})
        }
        Caption { visible: edit.task; text: "Due date and reminder  ·  optional, local time" }
        Field {
            id: due; visible: edit.task; width: parent.width
            placeholderText: "Due   YYYY-MM-DD"
            onTextEdited: edit.queue()
        }
        Field {
            id: alarm; visible: edit.task; width: parent.width
            placeholderText: "Remind   YYYY-MM-DD HH:MM"
            onTextEdited: edit.queue()
        }
        Caption { visible: !edit.valid; color: Style.accent; text: "Invalid date or time · previous schedule kept" }
        C.ScrollView {
            width: parent.width; height: edit.task ? 112 : Math.max(140, edit.height - 210)
            visible: !edit.preview
            clip: true
            C.TextArea {
                id: body
                textFormat: TextEdit.PlainText
                wrapMode: TextEdit.Wrap
                placeholderText: edit.task ? "Details" : "Write a note…   Markdown supported"
                color: Style.text; placeholderTextColor: Style.muted
                font { family: Style.fontFamily; pixelSize: Style.body }
                padding: 12; selectByMouse: true
                background: Rectangle { radius: Style.radius; color: Style.card; border.color: body.activeFocus ? Style.accent : Style.edgeLine }
                onTextChanged: if (edit.record && text !== edit.record.body) edit.queue()
            }
        }
        Text {
            visible: edit.preview
            width: parent.width; wrapMode: Text.Wrap
            textFormat: Text.RichText
            text: visible ? edit.markdown(body.text) : ""
            color: Style.text; font { family: Style.fontFamily; pixelSize: Style.body }
        }
        Row {
            spacing: 10
            Chip {
                visible: !edit.task; text: "Create task from note"
                enabled: !!(title.text.trim() || body.text.trim())
                onClicked: {
                    edit.save()
                    edit.store.convert(edit.record)
                    edit.task = true
                    edit.finish()
                }
            }
            Chip { primary: true; text: "Done"; enabled: edit.valid; onClicked: edit.finish() }
            Caption {
                anchors.verticalCenter: parent.verticalCenter
                text: edit.store.unsaved ? "Unsaved" : edit.dirty || edit.store.pendingWrites ? "Saving…" : "Auto-save"
            }
        }
    }
}
