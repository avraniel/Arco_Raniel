import QtQuick
import Quickshell.Io

Item {
    id: root
    property bool live: false
    property int current: 0
    property int count: 0
    property var windows: []
    property bool windowsLoaded: false
    readonly property string label: current ? "Desktop " + current + " of " + count : "KWin unavailable"
    readonly property string windowsScript: decodeURIComponent(Qt.resolvedUrl("kwin_windows.py").toString().replace(/^file:\/\//, ""))

    function activate(number: int) {
        if (number < 1 || number > count || change.running) return
        change.command = ["qdbus6", "org.kde.KWin", "/KWin", "setCurrentDesktop", String(number)]
        change.running = true
    }
    function refreshWindows() {
        if (windowQuery.running) return
        windowQuery.command = ["python3", root.windowsScript, "list"]
        windowQuery.running = true
    }
    function windowsForDesktop(number: int): var {
        return windows.filter(w => w.allDesktops || (w.desktops || []).includes(number))
    }
    function windowCountForDesktop(number: int): int {
        return windowsForDesktop(number).length
    }
    onCurrentChanged: if (count > 0) refreshWindows()
    onCountChanged: if (count > 0) refreshWindows()
    function focusWindow(windowId: string) {
        if (!windowId || windowFocus.running) return
        windowFocus.command = ["python3", root.windowsScript, "activate", windowId]
        windowFocus.running = true
    }
    Process {
        id: change
        onExited: if (!root.live) refresh.restart()
    }
    Process {
        id: windowQuery
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const parsed = text.trim() ? JSON.parse(text) : []
                    root.windows = Array.isArray(parsed) ? parsed : []
                    root.windowsLoaded = true
                } catch (error) {
                    root.windows = []
                }
            }
        }
    }
    Process {
        id: windowFocus
        onExited: if (!root.live) refresh.restart()
    }
    Timer {
        id: refresh
        interval: 3000
        repeat: true
        triggeredOnStart: true
        running: !root.live
        onTriggered: if (!query.running) query.running = true
    }
    Process {
        id: query
        command: ["sh", "-c", "a=$(qdbus6 org.kde.KWin /KWin currentDesktop) && b=$(qdbus6 org.kde.KWin /VirtualDesktopManager org.kde.KWin.VirtualDesktopManager.count) && echo \"$a $b\""]
        stdout: StdioCollector {
            onStreamFinished: {
                if (root.live) return
                const pair = text.trim().split(" ").map(Number)
                const valid = pair.length === 2 && pair[0] > 0 && pair[0] <= pair[1]
                root.count = valid ? pair[1] : 0
                root.current = valid ? pair[0] : 0
            }
        }
    }
}
