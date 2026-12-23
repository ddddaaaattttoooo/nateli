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
    property string cleanState: ""   // "", ask, busy or the result line

    Process {
        id: cleaner
        command: ["nateli-ctl", "clean"]
        stdout: StdioCollector { id: cleanOut }
        onExited: exitCode => page.cleanState = exitCode === 0 ? (cleanOut.text.trim().split("\n").pop() || I18n.t("Done."))
            : I18n.t("Clean up did not run (wrong password or cancelled).")
    }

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

    // nateli-report prints the file it wrote; copies the path when wl-copy is there
    Process {
        id: reporter
        command: ["sh", "-c", "f=$(nateli-report) && echo \"$f\" && { printf %s \"$f\" | wl-copy 2>/dev/null || true; }"]
        stdout: StdioCollector { onStreamFinished: page.report = text.trim() }
    }

    Process {
        id: health
        running: true
        // system checks, then this PC's hardware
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
            textFormat: Text.PlainText
            Layout.fillWidth: true
            wrapMode: Text.Wrap   // wrap instead of running under the buttons
            text: page.done ? I18n.t("This only reads the system, nothing is changed.") : I18n.t("Checking…")
            color: Theme.dim
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
        }
        // nateli-doctor explains each problem and fixes it after asking, in a terminal
        SettingsButton {
            // always shown: the doctor checks drivers, Lutris and old kernels too
            visible: page.done
            label: I18n.t("Find and fix problems"); selected: page.checks.some(c => c.status === "fail" || c.status === "warn" || c.status === "bad")
            onClicked: Quickshell.execDetached(["nateli-terminal", "-e", "sh", "-c",
                "nateli-doctor; echo; nateli-doctor fix; echo; read -p 'Press Enter to close' x"])
        }
        SettingsButton {
            visible: page.cleanState !== "ask"
            label: page.cleanState === "busy" ? I18n.t("Cleaning…") : I18n.t("Clean up")
            onClicked: if (page.cleanState !== "busy") page.cleanState = "ask"
        }
        SettingsButton {
            visible: page.cleanState === "ask"
            label: I18n.t("Yes, clean up"); selected: true
            onClicked: { page.cleanState = "busy"; cleaner.running = true }
        }
        SettingsButton {
            visible: page.cleanState === "ask"
            label: I18n.t("No")
            onClicked: page.cleanState = ""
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
        textFormat: Text.PlainText
        visible: page.cleanState !== ""
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        text: page.cleanState === "ask" ? I18n.t("Remove old kernels, unused packages and downloaded updates? Your files and apps stay.")
            : page.cleanState === "busy" ? I18n.t("Cleaning up, this can take a minute…") : page.cleanState
        color: Theme.fg
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
    }
    Text {
        textFormat: Text.PlainText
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
        textFormat: Text.PlainText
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
                    textFormat: Text.PlainText
                    text: page.mark(row.modelData.status)
                    color: page.color(row.modelData.status)
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                }
                Text {
                    textFormat: Text.PlainText
                    Layout.preferredWidth: 90
                    text: row.modelData.check
                    color: Theme.fg
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                }
                Text {
                    textFormat: Text.PlainText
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
    Item { Layout.fillHeight: true }   // keeps content at the top
}
