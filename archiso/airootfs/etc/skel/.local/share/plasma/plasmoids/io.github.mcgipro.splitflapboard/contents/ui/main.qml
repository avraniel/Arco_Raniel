import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore

PlasmoidItem {
    id: widget

    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: Plasmoid.formFactor === PlasmaCore.Types.Planar
        ? fullRepresentation : compactRepresentation

    implicitWidth: Plasmoid.configuration.showDate || Plasmoid.configuration.showSeconds ? 300 : 206
    implicitHeight: Plasmoid.configuration.showWeekday ? 164 : 122

    fullRepresentation: Board {
        use24Hour: widget.Plasmoid.configuration.use24Hour
        showWeekday: widget.Plasmoid.configuration.showWeekday
        showDate: widget.Plasmoid.configuration.showDate
        showSeconds: widget.Plasmoid.configuration.showSeconds
        animateTiles: widget.Plasmoid.configuration.animateTiles
        colorTheme: widget.Plasmoid.configuration.colorTheme
    }
}
