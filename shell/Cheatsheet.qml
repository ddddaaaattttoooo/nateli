import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

// Keyboard cheat sheet (Super+/). Opens by itself on the first login to a window manager.
// Keys come from nateli-keybinds, so changes in Settings > Keybinds show up here.
Overlay {
    id: sheet
    property bool firstTime: false
    signal done()
    onDismissed: done()

    property var binds: []
    readonly property bool hasWorkspaces: !/driftwm/i.test(Quickshell.env("XDG_CURRENT_DESKTOP") ?? "")
    function keyOf(action) { const b = binds.find(x => x.action === action); return b ? b.key : "" }
    // Workspaces 1-9 as one row when they follow the same pattern (super+1 ... super+9).
    function range(prefix, label) {
        const k = keyOf(prefix + "1")
        return k.endsWith("+1") && keyOf(prefix + "9") === k.slice(0, -1) + "9"
            ? [{ key: k.slice(0, -1) + "1-9", label: label }] : []
    }
    // Four directions as one row when they share the modifiers: Super + H J K L.
    function dirs(prefix, label) {
        const keys = ["left", "down", "up", "right"].map(d => keyOf(prefix + d))
        const base = keys[0].slice(0, keys[0].lastIndexOf("+") + 1)
        const ends = keys.map(k => k.slice(base.length))
        return base && keys.every(k => k.startsWith(base) && k.length === base.length + 1)
            ? [{ key: base + ends.join(" "), label: label }]
            : keys.map((k, i) => ({ key: k, label: KeyNames.label(prefix + ["left", "down", "up", "right"][i]) })).filter(r => r.key)
    }
    function rows(group) {
        if (group === "Workspaces") {
            if (!hasWorkspaces) return []
            return range("workspace-", "Go to workspace").concat(range("move-to-workspace-", "Send window to workspace"))
                .concat(binds.filter(b => /scratchpad/.test(b.action)).map(b => ({ key: b.key, label: KeyNames.label(b.action) })))
        }
        // Keys already in the big tiles, directions and workspaces are shown once, elsewhere.
        const tiles = essentials.map(e => keyOf(e.action))
        const out = binds.filter(b => KeyNames.group(b.action) === group && !tiles.includes(b.key)
                                      && !/workspace|scratchpad|^focus-|^move-/.test(b.action) && !b.key.startsWith("xf86"))
                         .map(b => ({ key: b.key, label: KeyNames.label(b.action) }))
        return group === "Windows" ? dirs("focus-", "Move focus").concat(dirs("move-", "Move window")).concat(out) : out
    }
    // The few keys a new user needs first.
    readonly property var essentials: [
        { action: "launcher", text: "Open apps" }, { action: "terminal", text: "Terminal" },
        { action: "settings", text: "Settings" }, { action: "close", text: "Close window" },
        { action: "control-center", text: "Quick settings" }, { action: "cheatsheet", text: "This cheat sheet" }
    ]

    Process {
        running: true
        command: ["nateli-keybinds", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = []
                for (const line of text.split("\n")) {
                    const at = line.indexOf(" = ")
                    if (at > 0) out.push({ key: line.slice(0, at), action: line.slice(at + 3) })
                }
                sheet.binds = out
            }
        }
    }

    Card {
        anchors.centerIn: parent
        width: Math.min(920, parent.width - 40)
        height: Math.min(col.implicitHeight + 48, parent.height - 40)
        clip: true

        ColumnLayout {
            id: col
            anchors { fill: parent; margins: 24 }
            spacing: 18

            ColumnLayout {
                spacing: 4
                Text { text: sheet.firstTime ? "Welcome to Nateli" : "Keyboard shortcuts"; color: Theme.fg; font.family: Theme.font; font.pixelSize: 22; font.bold: true }
                Text {
                    text: (sheet.firstTime ? "This window manager is run from the keyboard. Here are the keys to start with. " : "")
                          + "Super is the key with the Windows logo."
                    color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize
                    Layout.fillWidth: true; wrapMode: Text.WordWrap
                }
            }

            // Start here: big tiles.
            GridLayout {
                Layout.fillWidth: true
                columns: 3; rowSpacing: 10; columnSpacing: 10
                Repeater {
                    model: sheet.essentials.filter(e => sheet.keyOf(e.action))
                    Rectangle {
                        required property var modelData
                        Layout.fillWidth: true; Layout.preferredWidth: 1
                        implicitHeight: 64; radius: 12 * Theme.round
                        color: Theme.bgAlt
                        ColumnLayout {
                            anchors { left: parent.left; leftMargin: 14; verticalCenter: parent.verticalCenter }
                            spacing: 6
                            Text { text: modelData.text; color: Theme.fg; font.family: Theme.font; font.pixelSize: Theme.fontSize; font.bold: true }
                            KeyChips { combo: sheet.keyOf(modelData.action) }
                        }
                    }
                }
            }

            // Everything else, in columns.
            Flickable {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredHeight: lists.implicitHeight
                contentHeight: lists.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                GridLayout {
                    id: lists
                    width: parent.width
                    columns: 2
                    columnSpacing: 32; rowSpacing: 18
                    Repeater {
                        model: ["Windows", "Workspaces", "Apps and shell", "Media and screenshots"]
                        ColumnLayout {
                            id: grp
                            required property string modelData
                            readonly property var items: sheet.rows(modelData)
                            visible: items.length > 0
                            Layout.alignment: Qt.AlignTop
                            Layout.fillWidth: true; Layout.preferredWidth: 1
                            spacing: 6
                            Text { text: grp.modelData.toUpperCase(); color: Theme.dim; font.family: Theme.font; font.pixelSize: 10; font.bold: true; font.letterSpacing: 2 }
                            Repeater {
                                model: grp.items
                                RowLayout {
                                    required property var modelData
                                    Layout.fillWidth: true
                                    spacing: 8
                                    Text { Layout.fillWidth: true; text: modelData.label; color: Theme.fg; font.family: Theme.font; font.pixelSize: 11; elide: Text.ElideRight }
                                    KeyChips { combo: modelData.key }
                                }
                            }
                        }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Text {
                    Layout.fillWidth: true
                    text: "Change any of these in Settings > Keybinds. Super + / shows this again."
                    color: Theme.dim; font.family: Theme.font; font.pixelSize: 11; wrapMode: Text.WordWrap
                }
                SettingsButton { label: sheet.firstTime ? "Got it" : "Close"; selected: true; onClicked: sheet.done() }
            }
        }
    }
}
