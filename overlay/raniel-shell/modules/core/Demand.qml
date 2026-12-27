import QtQuick

// A consumer can disappear during hotplug without seeing active=false first.
QtObject {
    required property bool active
    required property string service
    required property var owner
    property bool registered: false
    function sync() {
        if (registered === active || !owner || !service) return
        owner[service] += active ? 1 : -1
        registered = active
    }
    onActiveChanged: sync()
    Component.onCompleted: sync()
    Component.onDestruction: if (registered && owner) owner[service]--
}
