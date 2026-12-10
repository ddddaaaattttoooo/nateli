import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

BarText {
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property bool muted: sink?.audio?.muted ?? false
    readonly property int percent: Math.round((sink?.audio?.volume ?? 0) * 100)

    text: muted ? "󰝟" : "󰕾" + ShellState.barSep + percent + "%"

    PwObjectTracker { objects: [sink] }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton
        onClicked: if (sink?.audio) sink.audio.muted = !sink.audio.muted
        onWheel: wheel => {
            if (!sink?.audio) return
            sink.audio.volume = Math.max(0, Math.min(1.5, sink.audio.volume + (wheel.angleDelta.y > 0 ? 0.05 : -0.05)))
        }
    }
}
