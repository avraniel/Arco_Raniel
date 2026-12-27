pragma ComponentBehavior: Bound
import QtQuick
import Quickshell.Io
import Quickshell.Services.Notifications

Item {
    id: events
    required property Workspaces spaces
    property bool listen: true
    property bool serverMode: false
    property bool available: false
    property bool dnd: false
    property var notices: []
    property var liveObjects: ({})
    signal previewRequested()
    signal noticeDismissed(int number)

    function accept(event) {
        switch (event.kind) {
        case "desktop":
            spaces.live = true
            spaces.count = event.count
            spaces.current = event.current
            break
        case "fallback":
            spaces.live = false
            break
        case "watch":
            if (!serverMode) {
                available = event.available
                if (!available) notices = []
            }
            break
        case "notice":
            if (available) {
                const replacement = notices.some(n => n.number === event.number || n.number === event.previous)
                notices = [event, ...notices.filter(n => n.number !== event.number && n.number !== event.previous)].slice(0, 20)
                if (event.preview && !replacement && !dnd) previewRequested()
            }
        }
    }

    function snapshot(n) {
        const actions = []
        const list = n.actions || []
        for (let i = 0; i < list.length; i++) {
            const action = list[i]
            if (action && action.identifier && action.text)
                actions.push({ id: action.identifier, text: action.text })
        }
        return {
            kind: "notice",
            number: n.id,
            previous: 0,
            app: (n.appName || n.desktopEntry || "Notification").slice(0, 80),
            appIcon: n.appIcon || "",
            image: n.image || "",
            title: (n.summary || "").slice(0, 200),
            body: (n.body || "").slice(0, 1000),
            urgency: n.urgency,
            actions: actions,
            resident: !!n.resident,
            transient: !!n.transient,
            preview: true
        }
    }

    function dropNotice(id: int) {
        const next = Object.assign({}, liveObjects)
        delete next[id]
        liveObjects = next
        notices = notices.filter(n => n.number !== id)
        noticeDismissed(id)
    }

    function handleNotification(n) {
        if (!n) return
        if (n.hints && n.hints["x-kde-user-action-feedback"] !== undefined) {
            n.expire()
            return
        }
        n.tracked = true
        const next = Object.assign({}, liveObjects)
        next[n.id] = n
        liveObjects = next
        n.closed.connect(() => events.dropNotice(n.id))
        const update = () => {
            if (events.liveObjects[n.id] !== n) return
            const item = events.snapshot(n)
            events.notices = events.notices.map(old => old.number === n.id ? item : old)
        }
        n.summaryChanged.connect(update)
        n.bodyChanged.connect(update)
        n.actionsChanged.connect(update)
        accept(snapshot(n))
    }

    function dismiss(item) {
        if (!item) return
        const live = liveObjects[item.number]
        if (live) {
            live.dismiss()
        } else {
            dropNotice(item.number)
        }
    }

    function clear() {
        const ids = notices.map(n => n.number)
        for (const id of ids) {
            const live = liveObjects[id]
            if (live) live.dismiss()
        }
        liveObjects = ({})
        notices = []
    }

    function invokeAction(item, actionId: string) {
        if (!item) return
        const live = liveObjects[item.number]
        if (!live) return
        const list = live.actions || []
        for (let i = 0; i < list.length; i++) {
            const action = list[i]
            if (action && action.identifier === actionId) {
                action.invoke()
                if (!live.resident) live.dismiss()
                return
            }
        }
    }

    Loader {
        id: serverLoader
        active: events.listen && events.serverMode
        onLoaded: events.available = true
        onActiveChanged: if (!active && events.serverMode) {
            events.available = false
            events.liveObjects = ({})
            events.notices = []
        }
        sourceComponent: Component {
            NotificationServer {
                keepOnReload: true
                persistenceSupported: false
                bodySupported: true
                bodyMarkupSupported: false
                bodyHyperlinksSupported: false
                bodyImagesSupported: false
                actionsSupported: true
                actionIconsSupported: false
                imageSupported: true
                inlineReplySupported: false
                onNotification: n => events.handleNotification(n)
            }
        }
    }

    Process {
        running: events.listen
        command: {
            const script = decodeURIComponent(Qt.resolvedUrl("plasma_events.py").toString().replace(/^file:\/\//, ""))
            return events.serverMode ? ["python3", script, "--no-notifications"] : ["python3", script]
        }
        stdout: SplitParser { onRead: line => events.accept(JSON.parse(line)) }
        onExited: {
            events.accept({kind: "fallback"})
            if (!events.serverMode) events.accept({kind: "watch", available: false})
        }
    }
}
