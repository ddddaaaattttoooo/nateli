import QtQuick
import QtQuick.Layouts
import Quickshell.Io

SettingsPage {
    id: page
    title: "Health"
    property var checks: []
    property bool done: false

    function color(status) {
        if (status === "fail") return Theme.red
        if (status === "warn") return Theme.fg
        return Theme.accent
    }
    function mark(status) {
        if (status === "fail") return "✕"
        if (status === "warn") return "▲"
        return "●"
    }

    Process {
        id: health
        running: true
        command: ["nateli-health"]
        stdout: StdioCollector {
            onStreamFinished: {
                const rows = []
                for (const line of text.split("\n")) {
                    const at = line.indexOf(": ")
                    if (at < 0) continue
                    const head = line.slice(0, at).split(" ")
                    rows.push({
                        status: head[0],
                        check: head.slice(1).join(" "),
                        text: line.slice(at + 2)
                    })
                }
                page.checks = rows
                page.done = true
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        Text {
            Layout.fillWidth: true
            text: page.done ? "This only reads the system, nothing is changed." : "Checking…"
            color: Theme.dim
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
        }
        SettingsButton {
            label: "Refresh"
            onClicked: {
                page.done = false
                health.running = true
            }
        }
    }
    Text {
        visible: page.done && page.checks.length === 0
        text: "nateli-health printed nothing."
        color: Theme.dim
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
    }
    ColumnLayout {
        Layout.fillWidth: true
        spacing: 8
        Repeater {
            model: page.checks
            RowLayout {
                id: row
                required property var modelData
                Layout.fillWidth: true
                spacing: 10
                Text {
                    text: page.mark(row.modelData.status)
                    color: page.color(row.modelData.status)
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                }
                Text {
                    Layout.preferredWidth: 90
                    text: row.modelData.check
                    color: Theme.fg
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                }
                Text {
                    Layout.fillWidth: true
                    wrapMode: Text.Wrap
                    text: row.modelData.text
                    color: Theme.dim
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                }
            }
        }
    }
    Item { Layout.fillHeight: true }   // keeps everything at the top
}
