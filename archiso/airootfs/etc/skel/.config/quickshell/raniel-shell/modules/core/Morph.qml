import QtQuick

// A single animated coordinate drives the contour, mask and reveal together.
QtObject {
    id: motion
    required property bool opened
    required property int revealMs
    property bool instant: Style.reduced
    property int classicCurve: Easing.OutQuart
    property int classicMs: revealMs
    property real value: opened ? 1 : 0
    readonly property real progress: Math.max(0, Math.min(1.05, value))
    readonly property real opacity: Style.classic || instant ? 1 : Math.max(0, Math.min(1, (progress - 0.17) / 0.75))
    Behavior on value {
        enabled: !motion.instant && !Style.reduced
        NumberAnimation {
            duration: Style.duration(Style.classic ? motion.classicMs : motion.opened ? motion.revealMs : Style.collapseMs)
            easing.type: Style.classic ? motion.classicCurve : Style.minimal ? Easing.OutQuad
                : !motion.opened ? Style.closeCurve : Style.elastic ? Easing.OutBack : Style.openCurve
            easing.overshoot: Style.overshoot
        }
    }
}
