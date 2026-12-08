import QtQuick
import QtQuick.Layouts
import Quickshell.Io

Item {
    id: root
    default property alias content: body.data
    property string title: ""
    property string pageTitle: ""
    property var status: ({})
    property string message: ""
    property var pendingCommand: []

    function refresh() { statusProcess.running = true }
    function run(args) {
        if (action.running) return
        pendingCommand = args
        action.running = true
        message = "Applying…"
    }
    function value(key, fallback) { return status[key] === undefined ? fallback : status[key] }

    Process {
        id: statusProcess
        command: ["nateli-ctl", "status"]
        stdout: StdioCollector {
            onStreamFinished: {
                const parsed = ({})
                for (const line of text.split("\n")) {
                    const at = line.indexOf("=")
                    if (at > 0) parsed[line.slice(0, at)] = line.slice(at + 1)
                }
                root.status = parsed
            }
        }
    }
    Process {
        id: action
        command: root.pendingCommand
        stderr: StdioCollector { id: actionErr }
        onExited: exitCode => {
            // Show why it failed (wrong password, missing package...); clear on success.
            root.message = exitCode === 0 ? "" : (actionErr.text.trim() || "Failed (exit code " + exitCode + ")")
            root.refresh()
        }
    }
    Component.onCompleted: refresh()

    ColumnLayout {
        anchors.fill: parent
        spacing: 16
        Text { text: root.title; color: Theme.fg; font.family: Theme.font; font.pixelSize: 24; font.bold: true }
        Text { visible: root.message.length > 0; text: root.message; color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
        ColumnLayout { id: body; Layout.fillWidth: true; Layout.fillHeight: true; spacing: 12 }
    }
}
