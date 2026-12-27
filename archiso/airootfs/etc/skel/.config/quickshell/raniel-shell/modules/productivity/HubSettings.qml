pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Dialogs
import Quickshell
import "../core"

Column {
    id: settings
    required property HubStore store
    readonly property bool dialogOpen: files.visible
    spacing: 8
    Caption {
        text: "Productivity Hub"
        color: Style.text
        font { pixelSize: 16; bold: true }
    }
    Flow {
        width: parent.width; spacing: 6
        Chip {
            selected: settings.store.prefs.available
            text: selected ? "Hub on" : "Hub off"
            onClicked: settings.store.prefs.available = !selected
        }
        Chip {
            text: settings.store.prefs.hoverOpen ? "Open on hover" : "Open on click"
            onClicked: settings.store.prefs.hoverOpen = !settings.store.prefs.hoverOpen
        }
        Chip {
            text: "Width  " + settings.store.prefs.panelWidth + " px"
            onClicked: {
                const p = settings.store.prefs
                p.panelWidth = p.panelWidth === 360 ? 384 : p.panelWidth === 384 ? 400 : 360
            }
        }
        Chip {
            selected: settings.store.prefs.counter
            text: selected ? "Counter on" : "Counter off"
            onClicked: settings.store.prefs.counter = !selected
        }
        Chip {
            selected: settings.store.prefs.reminders
            text: selected ? "Reminders on" : "Reminders off"
            onClicked: settings.store.prefs.reminders = !selected
        }
        Chip {
            selected: settings.store.prefs.shortcut
            text: selected ? "Shortcut on" : "Shortcut off"
            onClicked: settings.store.prefs.shortcut = !selected
        }
        Chip {
            visible: settings.store.prefs.shortcut
            text: "Configure in KDE ↗"
            onClicked: Quickshell.execDetached(["systemsettings", "kcm_keys"])
        }
    }
    Caption {
        visible: settings.store.prefs.shortcut
        text: settings.store.shortcutStatus
    }
    Flow {
        spacing: 6; width: parent.width
        enabled: settings.store.ready && !settings.store.transferOp
        Chip { text: "Backup"; onClicked: settings.store.transfer("backup", "") }
        Chip { text: "Export JSON"; onClicked: { files.fileMode = FileDialog.SaveFile; files.open() } }
        Chip { text: "Import JSON"; onClicked: { files.fileMode = FileDialog.OpenFile; files.open() } }
    }
    Caption {
        width: parent.width; wrapMode: Text.Wrap
        text: settings.store.message || "Import replaces your library after making a local backup."
    }
    FileDialog {
        id: files
        title: fileMode === FileDialog.SaveFile ? "Export Productivity Hub" : "Replace library from JSON (current data will be backed up)"
        nameFilters: ["JSON files (*.json)"]
        defaultSuffix: "json"
        onAccepted: {
            const url = selectedFile.toString()
            if (url.startsWith("file:///"))
                settings.store.transfer(fileMode === FileDialog.SaveFile ? "export" : "import", decodeURIComponent(url.slice(7)))
            else settings.store.message = "Choose a local file."
        }
    }
}
