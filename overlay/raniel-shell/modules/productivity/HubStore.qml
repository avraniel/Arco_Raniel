pragma ComponentBehavior: Bound
import QtQuick
import QtCore
import Quickshell.Io

Item {
    id: hub
    property alias prefs: prefs
    Settings {
        id: prefs
        location: StandardPaths.writableLocation(StandardPaths.GenericConfigLocation) + "/raniel-shell/productivity.ini"
        property bool available: true
        property bool hoverOpen: true
        property int panelWidth: 384
        property bool counter: true
        property bool reminders: true
        property bool shortcut: false
    }
    readonly property var categories: ["Personal", "Work", "Church", "Projects"]
    property var records: ({version: 1, notes: [], tasks: []})
    property bool ready: false
    property bool importing: false
    property string transferOp: ""
    property string message: ""
    property bool failed: false
    property int pendingWrites: 0
    property bool unsaved: false
    property string today: dateKey(new Date())
    readonly property int pending: records.tasks.filter(t => !t.completed).length
    readonly property int done: records.tasks.filter(t => t.completed === today).length
    readonly property int remaining: records.tasks.filter(t => !t.completed && t.due && t.due <= today).length
    property var activePanel: null
    property var editor: null
    property string shortcutStatus: ""
    signal toggle()
    Process {
        id: keys
        command: ["python3", "-B", decodeURIComponent(Qt.resolvedUrl("../launcher/global_shortcut.py").toString().slice(7)), "--hub"]
        running: prefs.available && prefs.shortcut
        stdout: SplitParser {
            onRead: line => {
                const state = JSON.parse(line).status
                if (state === "pressed") hub.toggle()
                else hub.shortcutStatus = state === "ready" ? "Assign Toggle Productivity Hub in KDE" : "KDE shortcut unavailable"
            }
        }
    }
    signal imported()
    function dateKey(now) { return Qt.formatDate(now, "yyyy-MM-dd") }
    function send(request) {
        if (request.op === "save") pendingWrites++
        worker.write(JSON.stringify(request) + "\n")
    }
    function transfer(op, path) {
        if (!ready || importing || transferOp) return
        if (editor) editor.finish()
        if (unsaved) {
            save()
            message = "Retrying save. Repeat the file operation after it succeeds."
            return
        }
        if (op === "import") importing = true
        transferOp = op
        pendingPath = path || ""
        message = "Working…"
        if (!pendingWrites) startTransfer()
    }
    property bool transferStarted: false
    property string pendingPath: ""
    function startTransfer() {
        if (unsaved) {
            transferOp = ""
            importing = false
            return
        }
        transferStarted = true
        send({op: transferOp, path: pendingPath})
    }
    function save() {
        if (ready && !importing) send({op: "save", data: records})
    }
    function blank(task) {
        const common = {id: Date.now() + "-" + Math.random(), title: "", body: "", category: categories[0]}
        return Object.assign(common, task ? {priority: "Medium", due: "", reminder: "", completed: "", sent: ""} : {pinned: false})
    }
    function put(task, entry, remove = false) {
        if (!ready || importing) return
        const key = task ? "tasks" : "notes"
        const list = records[key].slice()
        const i = list.findIndex(x => x.id === entry.id)
        if (remove) {
            if (i < 0) return
            list.splice(i, 1)
        } else if (i < 0) list.unshift(entry)
        else list[i] = entry
        records[key] = list
        recordsChanged()
        save()
    }
    function convert(note) {
        const task = blank(true)
        put(true, Object.assign(task, {title: note.title || "Untitled note", body: note.body, category: note.category}))
    }
    function checkReminders(now) {
        today = dateKey(now)
        if (!ready || importing || !prefs.available || !prefs.reminders) return
        const stamp = Qt.formatDateTime(now, "yyyy-MM-dd HH:mm")
        const due = records.tasks.filter(t => !t.completed && t.reminder && t.reminder <= stamp && t.sent !== t.reminder)
        if (!due.length) return
        for (const t of due) t.sent = t.reminder
        recordsChanged()
        send({op: "save", data: records, notify: true})
    }
    Timer {
        interval: 15000; repeat: true; running: hub.ready && prefs.available
        onTriggered: hub.checkReminders(new Date())
    }
    Process {
        id: worker
        stdinEnabled: true
        running: true
        command: ["python3", "-B", decodeURIComponent(Qt.resolvedUrl("storage.py").toString().slice(7))]
        stdout: SplitParser {
            onRead: line => {
                const reply = JSON.parse(line)
                if (reply.op === "save") {
                    hub.pendingWrites--
                    hub.unsaved = !!reply.error && !reply.saved
                    if (!hub.pendingWrites && hub.transferOp && !hub.transferStarted) hub.startTransfer()
                } else if (reply.op === hub.transferOp) {
                    hub.transferOp = ""
                    hub.transferStarted = false
                }
                if (reply.data) {
                    hub.records = reply.data
                    hub.ready = true
                    hub.importing = false
                    hub.imported()
                    hub.checkReminders(new Date())
                }
                if (reply.error || reply.message) {
                    if (reply.op === "import") hub.importing = false
                    hub.failed = !!reply.error
                    hub.message = reply.error || reply.message
                } else if (reply.saved && hub.failed) {
                    hub.failed = false
                    hub.message = ""
                }
            }
        }
        onExited: {
            hub.ready = false
            hub.failed = true
            if (!hub.message) hub.message = "Storage offline · restart Raniel Shell"
        }
    }
}
