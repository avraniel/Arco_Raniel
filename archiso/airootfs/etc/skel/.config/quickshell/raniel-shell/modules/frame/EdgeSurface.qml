import QtQuick
import QtQuick.Shapes
import "../core"

Item {
    id: surface
    required property real radius
    property bool mirror: false
    transform: Scale { origin.x: surface.width / 2; xScale: surface.mirror ? -1 : 1 }
    // The flares join the rail outside the input mask.
    Shape {
        visible: surface.width > 0
        anchors.fill: parent
        ShapePath {
            fillColor: Style.surface
            strokeWidth: 1
            strokeColor: Style.edgeLine
            startX: 0; startY: -surface.radius
            PathQuad { controlX: 0; controlY: 0; x: surface.radius; y: 0 }
            PathLine { x: surface.width - surface.radius; y: 0 }
            PathQuad { controlX: surface.width; controlY: 0; x: surface.width; y: surface.radius }
            PathLine { x: surface.width; y: surface.height - surface.radius }
            PathQuad { controlX: surface.width; controlY: surface.height; x: surface.width - surface.radius; y: surface.height }
            PathLine { x: surface.radius; y: surface.height }
            PathQuad { controlX: 0; controlY: surface.height; x: 0; y: surface.height + surface.radius }
        }
        Rectangle { x: -2; width: 3; height: surface.height; color: Style.surface }
    }
}
