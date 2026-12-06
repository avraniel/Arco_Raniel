import QtQuick

Canvas {
    id: backdrop

    property real cornerRadius: 10
    property color tint: "transparent"

    onCornerRadiusChanged: requestPaint()
    onTintChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    onPaint: {
        const ctx = getContext("2d");
        ctx.reset();

        ctx.beginPath();
        ctx.roundedRect(1, 1, width - 2, height - 2, cornerRadius, cornerRadius);
        ctx.clip();
        ctx.scale(width / 300, height / 122);

        ctx.fillStyle = Qt.tint("#1c3030", backdrop.tint);
        ctx.beginPath();
        ctx.ellipse(-54, 15, 322, 143);
        ctx.fill();

        ctx.fillStyle = Qt.tint("#23413d", backdrop.tint);
        ctx.beginPath();
        ctx.ellipse(-20, 32, 167, 107);
        ctx.fill();

        ctx.fillStyle = Qt.tint("#284943", backdrop.tint);
        ctx.beginPath();
        ctx.ellipse(129, -34, 171, 144);
        ctx.fill();
    }
}
