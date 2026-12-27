import QtQuick
import org.kde.plasma.plasmoid

WallpaperItem {
    id: root
    Rectangle { anchors.fill: parent; color: "#101018" }
    Image {
        anchors.fill: parent
        source: root.configuration.PosterUrl || ""
        fillMode: Image.PreserveAspectCrop
        clip: true
    }
    // Keep the poster visible even if Qt Multimedia cannot be loaded.
    Loader {
        anchors.fill: parent
        property url movie: root.configuration.VideoUrl || ""
        active: movie.toString().startsWith("file:///")
        source: "Playback.qml"
    }
}
