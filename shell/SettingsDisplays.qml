import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

// Screens on the window managers: resolution, refresh rate (or a custom one), scale, rotation,
// placement, on/off. Changes go through nateli-displays, which checks them and keeps them across
// logins. Resolution and refresh changes ask "keep?" and go back by themselves after 15 s.
SettingsPage {
    id: page
    title: I18n.t("Displays")
    property var outputs: []
    property string error: ""
    property var pendingCmd: []
    property var undo: null        // {name, opts} to go back to if not kept
    property int countdown: 0
    readonly property var scaleChoices: ["1", "1.25", "1.5", "1.75", "2"]
    readonly property var rotations: [{id: "normal", n: I18n.t("Normal")}, {id: "90", n: "90°"}, {id: "180", n: "180°"},
                                      {id: "270", n: "270°"}, {id: "flipped", n: I18n.t("Mirrored")}]

    function hz(r) { return Math.round(r * 100) / 100 }
    function modeOf(o) { return o.modes.find(m => m.current) ?? null }
    function apply(name, opts, askKeep) {
        if (action.running) return
        const o = outputs.find(x => x.name === name)
        const cur = o ? modeOf(o) : null
        const back = opts.includes("--transform") ? ["--transform", o ? (o.transform || "normal") : "normal"]
            : cur ? ["--mode", cur.width + "x" + cur.height + "@" + cur.refresh.toFixed(6) + "Hz"] : []
        undo = askKeep && back.length ? {name: name, opts: back} : null
        pendingCmd = ["nateli-displays", "set", name].concat(opts)
        error = ""
        action.running = true
    }

    Process {
        id: list
        running: true
        // On X11 (i3) nateli-displays reads xrandr and answers in the same shape.
        command: Quickshell.env("WAYLAND_DISPLAY") ? ["wlr-randr", "--json"] : ["nateli-displays", "list"]
        stdout: StdioCollector { onStreamFinished: { try { page.outputs = JSON.parse(text) } catch (e) { page.outputs = [] } } }
        stderr: StdioCollector { id: listErr }
        onExited: exitCode => {
            page.error = exitCode === 0 ? "" : (listErr.text.trim() || I18n.t("Could not read the displays."))
        }
    }
    // Niri turns variable refresh on only while a game shows, and reports it off until then: show what was picked.
    readonly property bool niri: (Quickshell.env("XDG_CURRENT_DESKTOP") || "").toLowerCase().includes("niri")
    property var vrrPicked: ({})
    Process {
        id: vrrList
        running: page.niri
        command: ["nateli-displays", "vrr"]
        stdout: StdioCollector {
            onStreamFinished: {
                const m = {}
                for (const l of text.trim().split("\n")) { const p = l.split(" "); if (p.length === 2) m[p[0]] = p[1] === "enabled" }
                page.vrrPicked = m
            }
        }
    }
    function vrrOn(o) { return page.niri && o.name in page.vrrPicked ? page.vrrPicked[o.name] : o.adaptive_sync === true }
    Process {
        id: action
        command: page.pendingCmd
        stderr: StdioCollector { id: actionErr }
        onExited: exitCode => {
            page.error = exitCode === 0 ? "" : (actionErr.text.trim() || "Failed (exit code " + exitCode + ")")
            if (exitCode === 0 && page.undo) page.countdown = 15
            else page.undo = null
            list.running = true
            if (page.niri) vrrList.running = true
        }
    }
    // "Keep these settings?" countdown; going back is just another set.
    Timer {
        interval: 1000; repeat: true; running: page.countdown > 0
        onTriggered: {
            page.countdown--
            if (page.countdown === 0 && page.undo) { const u = page.undo; page.undo = null; page.apply(u.name, u.opts, false) }
        }
    }

    component Label: Text { textFormat: Text.PlainText; color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize; Layout.topMargin: 6 }
    component Field: Rectangle {
        property alias text: input.text
        property alias hint: hintText.text
        property alias validator: input.validator
        signal accepted()
        implicitWidth: 110; implicitHeight: 34; radius: 4 * Theme.round
        color: Theme.bgAlt; border.color: input.activeFocus ? Theme.accent : Theme.border
        TextInput {
            id: input
            anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
            verticalAlignment: TextInput.AlignVCenter
            color: Theme.fg; font.family: Theme.font; font.pixelSize: Theme.fontSize
            selectByMouse: true
            onAccepted: parent.accepted()
            Text { textFormat: Text.PlainText; id: hintText; visible: !parent.text; color: Theme.dim; font: parent.font; anchors.verticalCenter: parent.verticalCenter }
        }
    }

    // Keep / go back banner
    Rectangle {
        visible: page.countdown > 0
        Layout.fillWidth: true
        implicitHeight: 54; radius: 8 * Theme.round
        color: Theme.bgAlt; border.color: Theme.accent
        RowLayout {
            anchors { fill: parent; margins: 10 }
            Text { textFormat: Text.PlainText; Layout.fillWidth: true; text: I18n.t("Keep this screen setting? Going back in ") + page.countdown + " s."; color: Theme.fg; font.family: Theme.font; font.pixelSize: Theme.fontSize }
            SettingsButton { label: I18n.t("Keep"); selected: true; onClicked: { page.undo = null; page.countdown = 0 } }
            SettingsButton { label: I18n.t("Go back"); onClicked: page.countdown = 1 }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        Text {
            textFormat: Text.PlainText
            Layout.fillWidth: true
            text: I18n.t("Changes apply right away and are kept for your next login.")
            color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize
        }
        SettingsButton { label: I18n.t("Refresh"); onClicked: list.running = true }
    }
    Text {
        textFormat: Text.PlainText
        visible: page.error.length > 0
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        text: page.error
        color: Theme.red; font.family: Theme.font; font.pixelSize: Theme.fontSize
    }

    Flickable {
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        contentHeight: outsCol.implicitHeight
        boundsBehavior: Flickable.StopAtBounds
        ColumnLayout {
            id: outsCol
            width: parent.width
            spacing: 22
            Repeater {
                model: page.outputs
                ColumnLayout {
                    id: out
                    required property var modelData
                    readonly property var cur: page.modeOf(modelData)
                    // Unique resolutions, largest first; refresh rates for the chosen one.
                    readonly property var sizes: [...new Set(modelData.modes.map(m => m.width + "x" + m.height))]
                        .sort((a, b) => b.split("x")[0] * b.split("x")[1] - a.split("x")[0] * a.split("x")[1])
                    property string size: cur ? cur.width + "x" + cur.height : (sizes[0] ?? "")
                    readonly property var rates: modelData.modes.filter(m => m.width + "x" + m.height === size).map(m => m.refresh).sort((a, b) => b - a)
                    readonly property var others: page.outputs.filter(o => o.name !== modelData.name && o.enabled)
                    Layout.fillWidth: true
                    spacing: 6

                    RowLayout {
                        Layout.fillWidth: true
                        Text { textFormat: Text.PlainText; text: out.modelData.name; color: Theme.fg; font.family: Theme.font; font.pixelSize: 15; font.bold: true }
                        Text { textFormat: Text.PlainText; Layout.fillWidth: true; text: [out.modelData.make, out.modelData.model].filter(x => x).join(" "); color: Theme.dim; font.family: Theme.font; font.pixelSize: 11; elide: Text.ElideRight }
                        SettingsButton {
                            visible: page.outputs.length > 1
                            label: out.modelData.enabled ? I18n.t("Turn off") : I18n.t("Turn on")
                            onClicked: page.apply(out.modelData.name, [out.modelData.enabled ? "--off" : "--on"], false)
                        }
                    }

                    ColumnLayout {
                        visible: out.modelData.enabled
                        Layout.fillWidth: true
                        spacing: 6

                        Label { text: I18n.t("Resolution") }
                        Flow {
                            Layout.fillWidth: true
                            spacing: 6
                            Repeater {
                                model: out.sizes
                                SettingsButton {
                                    required property string modelData
                                    label: modelData.replace("x", " × ")
                                    selected: out.size === modelData
                                    onClicked: {
                                        out.size = modelData
                                        const best = out.modelData.modes.filter(m => m.width + "x" + m.height === modelData).sort((a, b) => b.refresh - a.refresh)[0]
                                        page.apply(out.modelData.name, ["--mode", modelData + "@" + best.refresh.toFixed(6) + "Hz"], true)
                                    }
                                }
                            }
                        }

                        Label { text: I18n.t("Refresh rate") }
                        Flow {
                            Layout.fillWidth: true
                            spacing: 6
                            Repeater {
                                model: out.rates
                                SettingsButton {
                                    required property real modelData
                                    label: page.hz(modelData) + I18n.t(" Hz")
                                    selected: out.cur !== null && out.cur.width + "x" + out.cur.height === out.size && Math.abs(out.cur.refresh - modelData) < 0.01
                                    onClicked: page.apply(out.modelData.name, ["--mode", out.size + "@" + modelData.toFixed(6) + "Hz"], true)
                                }
                            }
                            // Custom refresh rate for the chosen resolution (the screen may refuse it).
                            Field {
                                id: customHz
                                hint: I18n.t("Custom Hz")
                                validator: RegularExpressionValidator { regularExpression: /\d{2,3}(\.\d{1,3})?/ }
                                onAccepted: if (text) page.apply(out.modelData.name, ["--custom-mode", out.size + "@" + text + "Hz"], true)
                            }
                            SettingsButton { visible: customHz.text !== ""; label: I18n.t("Try"); onClicked: customHz.accepted() }
                        }

                        Label { text: I18n.t("Scale") }
                        Flow {
                            Layout.fillWidth: true
                            spacing: 6
                            Repeater {
                                model: page.scaleChoices
                                SettingsButton {
                                    required property string modelData
                                    label: modelData + "×"
                                    selected: Math.abs(out.modelData.scale - parseFloat(modelData)) < 0.001
                                    onClicked: page.apply(out.modelData.name, ["--scale", modelData], false)
                                }
                            }
                            Field {
                                hint: I18n.t("Custom")
                                validator: RegularExpressionValidator { regularExpression: /[0-4](\.\d{1,2})?/ }
                                onAccepted: if (text) page.apply(out.modelData.name, ["--scale", text], false)
                            }
                        }

                        Label { text: I18n.t("Rotation") }
                        Flow {
                            Layout.fillWidth: true
                            spacing: 6
                            Repeater {
                                model: page.rotations
                                SettingsButton {
                                    required property var modelData
                                    label: modelData.n
                                    selected: out.modelData.transform === modelData.id
                                    onClicked: page.apply(out.modelData.name, ["--transform", modelData.id], true)
                                }
                            }
                        }

                        Label { visible: out.modelData.adaptive_sync !== undefined; text: I18n.t("Variable refresh (FreeSync / G-Sync)") }
                        Flow {
                            Layout.fillWidth: true
                            visible: out.modelData.adaptive_sync !== undefined
                            spacing: 6
                            SettingsButton { label: I18n.t("On"); selected: page.vrrOn(out.modelData); onClicked: page.apply(out.modelData.name, ["--adaptive-sync", "enabled"], false) }
                            SettingsButton { label: I18n.t("Off"); selected: !page.vrrOn(out.modelData); onClicked: page.apply(out.modelData.name, ["--adaptive-sync", "disabled"], false) }
                        }

                        // Placement next to another screen (only with two or more).
                        Label { visible: out.others.length > 0; text: I18n.t("Place it") }
                        Repeater {
                            model: out.others
                            Flow {
                                required property var modelData
                                Layout.fillWidth: true
                                spacing: 6
                                Repeater {
                                    model: [{f: "--left-of", n: I18n.t("Left of")}, {f: "--right-of", n: I18n.t("Right of")}, {f: "--above", n: I18n.t("Above")}, {f: "--below", n: I18n.t("Below")}]
                                    SettingsButton {
                                        required property var modelData
                                        label: modelData.n + " " + parent.modelData.name
                                        onClicked: page.apply(out.modelData.name, [modelData.f, parent.modelData.name], false)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
