import QtQuick
import QtQuick.Layouts
import Quickshell.Io

SettingsPage {
    id: page
    title: "Displays"
    property var outputs: []
    property string error: ""
    property var pendingCmd: []
    readonly property var scaleChoices: ["1", "1.25", "1.5", "2"]

    // wlr-randr prints one unindented header line per output, then indented fields.
    function parse(txt) {
        const outs = []
        let out = null
        let inModes = false
        for (const raw of txt.split("\n")) {
            if (raw.length === 0) continue
            if (!raw.startsWith(" ")) {
                const sp = raw.indexOf(" ")
                out = {
                    name: sp > 0 ? raw.slice(0, sp) : raw,
                    modes: [],
                    scale: "1",
                    enabled: true
                }
                outs.push(out)
                inModes = false
                continue
            }
            if (!out) continue
            const line = raw.trim()
            if (line === "Modes:") {
                inModes = true
                continue
            }
            if (inModes) {
                const m = line.match(/^(\d+x\d+) px, ([\d.]+) Hz(.*)$/)
                if (m) {
                    out.modes.push({
                        id: m[1] + "@" + m[2] + "Hz",
                        label: m[1] + " @ " + Math.round(parseFloat(m[2]) * 10) / 10 + " Hz",
                        current: m[3].indexOf("current") >= 0
                    })
                    continue
                }
                inModes = false
            }
            const sc = line.match(/^Scale: ([\d.]+)$/)
            if (sc) out.scale = sc[1]
            const en = line.match(/^Enabled: (\w+)$/)
            if (en) out.enabled = en[1] === "yes"
        }
        return outs
    }

    function apply(args) {
        if (action.running) return
        pendingCmd = args
        error = ""
        action.running = true
    }

    Process {
        id: list
        running: true
        command: ["wlr-randr"]
        stdout: StdioCollector { onStreamFinished: page.outputs = page.parse(text) }
        stderr: StdioCollector { id: listErr }
        onExited: exitCode => {
            page.error = exitCode === 0 ? "" : (listErr.text.trim() || "Could not read the displays. This needs a Wayland session.")
        }
    }
    Process {
        id: action
        command: page.pendingCmd
        stderr: StdioCollector { id: actionErr }
        onExited: exitCode => {
            page.error = exitCode === 0 ? "" : (actionErr.text.trim() || "Failed (exit code " + exitCode + ")")
            list.running = true
        }
    }

    RowLayout {
        Layout.fillWidth: true
        Text {
            Layout.fillWidth: true
            text: "Changes apply right away. This only changes the current session."
            color: Theme.dim
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
        }
        SettingsButton {
            label: "Refresh"
            onClicked: list.running = true
        }
    }
    Text {
        visible: page.error.length > 0
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        text: page.error
        color: Theme.dim
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
    }
    Text {
        visible: page.outputs.length === 0 && page.error.length === 0
        text: "Looking for displays…"
        color: Theme.dim
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
    }
    ColumnLayout {
        Layout.fillWidth: true
        spacing: 14
        Repeater {
            model: page.outputs
            ColumnLayout {
                id: out
                required property var modelData
                Layout.fillWidth: true
                spacing: 6
                Text {
                    text: out.modelData.name + (out.modelData.enabled ? "" : " (turned off)")
                    color: Theme.fg
                    font.family: Theme.font
                    font.pixelSize: 15
                }
                Text { text: "Resolution"; color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                Flow {
                    Layout.fillWidth: true
                    spacing: 6
                    Repeater {
                        model: out.modelData.modes
                        SettingsButton {
                            required property var modelData
                            label: modelData.label
                            selected: modelData.current
                            onClicked: page.apply(["wlr-randr", "--output", out.modelData.name, "--mode", modelData.id])
                        }
                    }
                }
                Text { text: "Scale"; color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize; Layout.topMargin: 4 }
                Flow {
                    Layout.fillWidth: true
                    spacing: 6
                    Repeater {
                        model: page.scaleChoices
                        SettingsButton {
                            required property string modelData
                            label: modelData + "×"
                            selected: Math.abs(parseFloat(out.modelData.scale) - parseFloat(modelData)) < 0.001
                            onClicked: page.apply(["wlr-randr", "--output", out.modelData.name, "--scale", modelData])
                        }
                    }
                }
            }
        }
    }
}
