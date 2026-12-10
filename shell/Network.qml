import QtQuick
import Quickshell
import Quickshell.Io

// Network state from NetworkManager. Event-driven: re-reads only when `nmcli monitor` reports a change.
BarText {
    id: root
    property string label: "󰤮"

    text: label

    Process {
        id: query
        command: ["nmcli", "-t", "-f", "TYPE,STATE,CONNECTION", "device"]
        stdout: StdioCollector {
            onStreamFinished: {
                let out = "󰤮"
                for (const line of text.split("\n")) {
                    const f = line.split(":")
                    if (f[1] !== "connected") continue
                    if (f[0] === "ethernet") { out = "󰈀"; break }
                    if (f[0] === "wifi") out = "󰤨 " + f.slice(2).join(":")
                }
                root.label = out
            }
        }
    }

    Process {
        running: true
        // Ends with the shell; otherwise every logout left one nmcli running.
        command: ["setpriv", "--pdeathsig", "TERM", "nmcli", "monitor"]
        stdout: SplitParser { onRead: query.running = true }
    }

    Component.onCompleted: query.running = true

    MouseArea {
        anchors.fill: parent
        onClicked: Quickshell.execDetached(["rofi-wifi-menu"])
    }
}
