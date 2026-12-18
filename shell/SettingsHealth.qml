import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

SettingsPage {
    id: page
    title: I18n.t("Health")
    property var checks: []
    property bool done: false
    property string report: ""

    function color(status) {
        if (status === "fail" || status === "bad") return Theme.red
        if (status === "warn") return Theme.fg
        if (status === "none") return Theme.dim
        return Theme.accent
    }
    function mark(status) {
        if (status === "fail" || status === "bad") return "✕"
        if (status === "warn") return "▲"
        if (status === "none") return "○"
        return "●"
    }

    // nateli-report prints the file it wrote; the path is also copied when wl-copy is there.
    Process {
        id: reporter
        command: ["sh", "-c", "f=$(nateli-report) && echo \"$f\" && { printf %s \"$f\" | wl-copy 2>/dev/null || true; }"]
        stdout: StdioCollector { onStreamFinished: page.report = text.trim() }
    }

    Process {
        id: health
        running: true
        // System checks, then this PC's hardware (Wi-Fi, graphics, sound, Bluetooth, touchpad, webcam).
        command: ["sh", "-c", "nateli-health; nateli-hwcheck"]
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
            wrapMode: Text.Wrap   // three buttons share the row: wrap instead of running under them
            text: page.done ? I18n.t("This only reads the system, nothing is changed.") : I18n.t("Checking…")
            color: Theme.dim
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
        }
        // nateli-doctor explains each problem and fixes it after asking (in a terminal, asks for the password).
        SettingsButton {
            // Always shown: the doctor also checks drivers, Lutris and old kernels, which this list doesn't.
            visible: page.done
            label: I18n.t("Find and fix problems"); selected: page.checks.some(c => c.status === "fail" || c.status === "warn" || c.status === "bad")
            onClicked: Quickshell.execDetached(["nateli-terminal", "-e", "sh", "-c",
                "nateli-doctor; echo; nateli-doctor fix; echo; read -p 'Press Enter to close' x"])
        }
        SettingsButton {
            label: I18n.t("Report a problem")
            onClicked: { page.report = "…"; reporter.running = true }
        }
        SettingsButton {
            label: I18n.t("Refresh")
            onClicked: {
                page.done = false
                health.running = true
            }
        }
    }
    Text {
        visible: page.report !== ""
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        text: page.report === "…" ? I18n.t("Writing the report…")
            : I18n.t("Report saved: %1. Send this file on Discord or in a GitHub issue. Your name, network addresses and serial numbers are left out.").arg(page.report)
        color: Theme.fg
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
    }
    Text {
        visible: page.done && page.checks.length === 0
        text: I18n.t("nateli-health printed nothing.")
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
