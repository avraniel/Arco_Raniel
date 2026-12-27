pragma ComponentBehavior: Bound
import QtQuick
Row {
    id: choices
    required property var options
    required property string current
    signal picked(string value)
    spacing: 4
    Repeater {
        model: choices.options
        Chip {
            required property string modelData
            width: (choices.width + choices.spacing) / choices.options.length - choices.spacing
            text: modelData
            selected: choices.current === text
            onClicked: choices.picked(text)
        }
    }
}
