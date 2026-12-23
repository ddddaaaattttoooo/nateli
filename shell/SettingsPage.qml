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
    // Set on pages with a Reset button: look, bar or input (nateli-setup reset; Undo on the Look page goes back).
    property string resetPage: ""

    function refresh() { statusProcess.running = true }
    function run(args) {
        // One change at a time (the first scheduler pick installs packages): say so instead of ignoring the click.
        if (action.running) { message = I18n.t("Still applying the last change, wait a moment…"); return }
        pendingCommand = args
        action.running = true
        message = I18n.t("Applying…")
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
            root.message = exitCode === 0 ? "" : (actionErr.text.trim() || I18n.t("Failed (exit code ") + exitCode + ")")
            root.refresh()
        }
    }
    Component.onCompleted: refresh()

    ColumnLayout {
        anchors.fill: parent
        spacing: 16
        RowLayout {
            Layout.fillWidth: true
            Text { textFormat: Text.PlainText; Layout.fillWidth: true; text: root.title; color: Theme.fg; font.family: Theme.font; font.pixelSize: 24; font.bold: true }
            SettingsButton { visible: root.resetPage !== ""; label: I18n.t("Reset this page"); onClicked: root.run(["nateli-setup", "reset", root.resetPage]) }
        }
        Text { textFormat: Text.PlainText; visible: root.message.length > 0; text: root.message; color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
        ColumnLayout { id: body; Layout.fillWidth: true; Layout.fillHeight: true; spacing: 12 }
    }
}
