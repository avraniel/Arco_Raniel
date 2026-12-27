pragma ComponentBehavior: Bound
import QtQuick
import org.kde.taskmanager as Tasks
import org.kde.kirigami as Kirigami
import "../core"

ListView {
    id: apps
    signal preview(var entry, real centerY)
    signal leave()
    signal activated()
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    model: Tasks.TasksModel {
        id: tasks
        groupMode: Tasks.TasksModel.GroupDisabled
    }
    delegate: Rectangle {
        id: tile
        required property int index
        required property var model
        readonly property string uuid: String(model.WinIdList?.[0] ?? "")
        width: apps.width
        height: model.IsWindow && uuid ? 38 : 0
        visible: height > 0
        radius: 12
        color: hit.containsMouse ? Style.raised : model.IsActive ? Style.selected : "transparent"
        Kirigami.Icon {
            anchors.centerIn: parent
            width: 26; height: 26
            source: tile.model.decoration
            fallback: "application-x-executable"
            opacity: tile.model.IsMinimized ? 0.6 : 1
        }
        Rectangle {
            visible: tile.model.IsActive
            anchors.verticalCenter: parent.verticalCenter
            width: 3; height: 16; radius: 1.5
            color: Style.accent
        }
        MouseArea {
            id: hit
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onEntered: apps.preview({id: tile.uuid, title: tile.model.display, cls: tile.model.AppName,
                desktopFile: tile.model.AppId, minimized: tile.model.IsMinimized},
                tile.mapToItem(apps, 0, tile.height / 2).y)
            onExited: apps.leave()
            onClicked: {
                tasks.requestActivate(tasks.index(tile.index, 0))
                apps.activated()
            }
        }
    }
    onMovementStarted: leave()
}
