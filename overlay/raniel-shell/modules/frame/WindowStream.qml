pragma ComponentBehavior: Bound
import QtQuick
import org.kde.taskmanager as Tasks
import org.kde.pipewire as PW

Item {
    id: stream
    required property string windowId
    readonly property bool ready: video.ready
    Tasks.ScreencastingRequest {
        id: request
        uuid: stream.windowId
    }
    PW.PipeWireSourceItem {
        id: video
        anchors.fill: parent
        nodeId: request.nodeId
        visible: nodeId > 0
    }
}
