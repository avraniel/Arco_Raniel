import QtQuick
import QtMultimedia

VideoOutput {
    id: output
    fillMode: VideoOutput.PreserveAspectCrop
    clip: true
    visible: player.error === MediaPlayer.NoError && videoSink.videoSize.width > 0
    MediaPlayer {
        id: player
        source: output.parent ? output.parent.movie : ""
        videoOutput: output
        audioOutput: null
        loops: MediaPlayer.Infinite
        autoPlay: true
    }
}
