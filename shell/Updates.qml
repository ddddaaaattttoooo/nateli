import QtQuick
import Quickshell
import Quickshell.Io

// Pending updates in the bar: hidden when there are none. Checks 5 min after login, then every 3 h.
BarText {
    id: root
    property int count: 0
    readonly property bool shown: count > 0
    visible: shown
    text: "󰚰" + ShellState.barSep + count

    Process {
        id: check
        // -M: fetch the package lists into memory only (no root needed), -u: updates, -n: dry run.
        command: ["xbps-install", "-Mun"]
        stdout: StdioCollector {
            onStreamFinished: root.count = text.split("\n").filter(l => l.trim() !== "").length
        }
    }
    Timer { interval: 5 * 60 * 1000; running: true; onTriggered: check.running = true }
    Timer { interval: 3 * 60 * 60 * 1000; repeat: true; running: true; onTriggered: check.running = true }

    MouseArea {
        anchors.fill: parent
        onClicked: {
            Quickshell.execDetached(["nateli-terminal", "-e", "nateli-update"])
            root.count = 0
        }
    }
}
