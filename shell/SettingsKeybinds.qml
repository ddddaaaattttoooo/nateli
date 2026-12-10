import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

// Keys for River, Sway, Niri and driftwm, from ~/.config/nateli/keybinds.conf (nateli-keybinds).
// Grouped and searchable; click a shortcut to change or remove it, "Add shortcut" for a new one.
// Every change is checked and applied to all window managers by `nateli-keybinds set/unset`.
SettingsPage {
    id: page
    title: "Keybinds"
    property var binds: []      // [{key, action}]
    property var actions: []    // every action nateli-keybinds knows
    property string editing: "" // key of the row being edited, "+" while adding
    readonly property string file: Quickshell.env("HOME") + "/.config/nateli/keybinds.conf"

    // Friendly names and groups for actions.
    function label(a) {
        const names = {
            "terminal": "Terminal", "launcher": "App launcher", "settings": "Settings", "dashboard": "Dashboard",
            "control-center": "Control center", "toggle-bar": "Show or hide the bar", "clipboard": "Clipboard history",
            "lock": "Lock screen", "power-menu": "Power menu", "wifi-menu": "Wi-Fi menu", "bluetooth-menu": "Bluetooth menu",
            "nightlight": "Night light", "close": "Close window", "fullscreen": "Fullscreen", "float": "Float window",
            "quit": "Log out", "scratchpad": "Show scratchpad", "to-scratchpad": "Send window to scratchpad",
            "volume-up": "Volume up", "volume-down": "Volume down", "volume-mute": "Mute",
            "brightness-up": "Brightness up", "brightness-down": "Brightness down",
            "screenshot-area": "Screenshot of an area", "screenshot-screen": "Screenshot of the screen"
        }
        if (names[a]) return names[a]
        let m = a.match(/^move-to-workspace-(\d)$/); if (m) return "Move window to workspace " + m[1]
        m = a.match(/^workspace-(\d)$/); if (m) return "Workspace " + m[1]
        m = a.match(/^focus-(\w+)$/); if (m) return "Focus " + m[1]
        m = a.match(/^move-(\w+)$/); if (m) return "Move window " + m[1]
        return a
    }
    function group(a) {
        if (/workspace/.test(a)) return "Workspaces"
        if (/^(close|fullscreen|float|quit|focus-|move-|scratchpad|to-scratchpad)/.test(a)) return "Windows"
        if (/^(volume|brightness|screenshot)/.test(a)) return "Media and screenshots"
        return "Apps and shell"
    }
    readonly property var groups: ["Apps and shell", "Windows", "Workspaces", "Media and screenshots"]
    function shown(b) {
        const q = search.text.toLowerCase().trim()
        return !q || label(b.action).toLowerCase().includes(q) || b.key.includes(q) || b.action.includes(q)
    }
    function chipName(p) {
        const n = { "super": "Super", "shift": "Shift", "ctrl": "Ctrl", "alt": "Alt", "return": "Enter", "space": "Space",
                    "escape": "Esc", "backspace": "Backspace", "delete": "Del", "comma": ",", "period": ".", "print": "Print",
                    "left": "←", "right": "→", "up": "↑", "down": "↓", "tab": "Tab",
                    "xf86audioraisevolume": "Vol +", "xf86audiolowervolume": "Vol −", "xf86audiomute": "Mute",
                    "xf86monbrightnessup": "Bright +", "xf86monbrightnessdown": "Bright −" }
        return n[p] || p.toUpperCase()
    }

    Process {
        id: list
        command: ["nateli-keybinds", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = []
                for (const line of text.split("\n")) {
                    const at = line.indexOf(" = ")
                    if (at > 0) out.push({ key: line.slice(0, at), action: line.slice(at + 3) })
                }
                page.binds = out
            }
        }
    }
    Process {
        id: actionList
        command: ["nateli-keybinds", "actions"]
        stdout: StdioCollector { onStreamFinished: page.actions = text.trim().split("\n").filter(a => a) }
    }
    Component.onCompleted: { list.running = true; actionList.running = true }
    onMessageChanged: if (message === "") { list.running = true; page.editing = "" }

    // Shortcut as key chips: [Super] + [Shift] + [Q]
    component Chips: Row {
        property string combo
        spacing: 4
        Repeater {
            model: parent.combo ? parent.combo.split("+") : []
            Row {
                required property string modelData
                required property int index
                spacing: 4
                Text { visible: index > 0; text: "+"; color: Theme.dim; font.family: Theme.font; font.pixelSize: 10; anchors.verticalCenter: parent.verticalCenter }
                Rectangle {
                    width: Math.max(24, chipText.implicitWidth + 14); height: 24; radius: 6
                    color: Theme.bg; border.color: Theme.border
                    Rectangle { anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 1 } height: 2; radius: 1; color: Theme.border }
                    Text { id: chipText; anchors.centerIn: parent; anchors.verticalCenterOffset: -1; text: page.chipName(modelData); color: Theme.fg; font.family: Theme.font; font.pixelSize: 10; font.bold: true }
                }
            }
        }
    }

    // Editor: modifier toggles, a box that records the next key, action picker when adding.
    component Editor: ColumnLayout {
        id: ed
        property string oldKey: ""        // "" when adding
        property string action: ""
        property var mods: []
        property string key: ""
        readonly property string combo: ["super", "ctrl", "alt", "shift"].filter(m => mods.includes(m)).concat(key ? [key] : []).join("+")
        spacing: 10
        Component.onCompleted: {
            if (oldKey) { const p = oldKey.split("+"); key = p.pop(); mods = p }
            else mods = ["super"]
            capture.forceActiveFocus()
        }
        function toggle(m) { mods = mods.includes(m) ? mods.filter(x => x !== m) : mods.concat([m]) }
        function keyName(e) {
            const k = e.key
            if (k >= Qt.Key_A && k <= Qt.Key_Z) return String.fromCharCode(k).toLowerCase()
            if (k >= Qt.Key_0 && k <= Qt.Key_9) return String.fromCharCode(k)
            if (k >= Qt.Key_F1 && k <= Qt.Key_F12) return "f" + (k - Qt.Key_F1 + 1)
            const m = {}
            m[Qt.Key_Return] = "return"; m[Qt.Key_Enter] = "return"; m[Qt.Key_Space] = "space"; m[Qt.Key_Tab] = "tab"
            m[Qt.Key_Escape] = "escape"; m[Qt.Key_Backspace] = "backspace"; m[Qt.Key_Delete] = "delete"
            m[Qt.Key_Comma] = "comma"; m[Qt.Key_Period] = "period"; m[Qt.Key_Left] = "left"; m[Qt.Key_Right] = "right"
            m[Qt.Key_Up] = "up"; m[Qt.Key_Down] = "down"; m[Qt.Key_Print] = "print"
            m[Qt.Key_VolumeUp] = "xf86audioraisevolume"; m[Qt.Key_VolumeDown] = "xf86audiolowervolume"; m[Qt.Key_VolumeMute] = "xf86audiomute"
            m[Qt.Key_MonBrightnessUp] = "xf86monbrightnessup"; m[Qt.Key_MonBrightnessDown] = "xf86monbrightnessdown"
            return m[k] || ""
        }

        // Action picker (adding only): search, then click one.
        ColumnLayout {
            visible: !ed.oldKey
            Layout.fillWidth: true
            spacing: 6
            Text { text: ed.action ? "Does: " + page.label(ed.action) : "What should it do?"; color: Theme.fg; font.family: Theme.font; font.pixelSize: 11; font.bold: true }
            Rectangle {
                visible: !ed.action
                Layout.fillWidth: true; implicitHeight: 30; radius: 6
                color: Theme.bg; border.color: Theme.border
                TextInput {
                    id: actionSearch
                    anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                    verticalAlignment: TextInput.AlignVCenter
                    color: Theme.fg; font.family: Theme.font; font.pixelSize: 11
                    Text { visible: !parent.text; text: "Search actions"; color: Theme.dim; font: parent.font; anchors.verticalCenter: parent.verticalCenter }
                }
            }
            Flow {
                visible: !ed.action
                Layout.fillWidth: true
                spacing: 6
                Repeater {
                    model: page.actions.filter(a => { const q = actionSearch.text.toLowerCase(); return !q || page.label(a).toLowerCase().includes(q) || a.includes(q) }).slice(0, 16)
                    SettingsButton { required property string modelData; label: page.label(modelData); onClicked: { ed.action = modelData; capture.forceActiveFocus() } }
                }
            }
        }

        RowLayout {
            spacing: 6
            Repeater {
                model: ["super", "ctrl", "alt", "shift"]
                SettingsButton {
                    required property string modelData
                    implicitWidth: 64
                    label: page.chipName(modelData)
                    selected: ed.mods.includes(modelData)
                    onClicked: { ed.toggle(modelData); capture.forceActiveFocus() }
                }
            }
            Text { text: "+"; color: Theme.dim; font.family: Theme.font }
            Rectangle {
                implicitWidth: 150; implicitHeight: 34; radius: 6
                color: Theme.bg
                border.width: capture.activeFocus ? 2 : 1
                border.color: capture.activeFocus ? Theme.accent : Theme.border
                Item {
                    id: capture
                    anchors.fill: parent
                    focus: true
                    Keys.onPressed: e => {
                        const n = ed.keyName(e)
                        if (!n) return
                        ed.key = n
                        // Modifiers held while pressing count too (keys the window manager grabs never get here).
                        const m = []
                        if (e.modifiers & Qt.MetaModifier) m.push("super")
                        if (e.modifiers & Qt.ControlModifier) m.push("ctrl")
                        if (e.modifiers & Qt.AltModifier) m.push("alt")
                        if (e.modifiers & Qt.ShiftModifier) m.push("shift")
                        if (m.length) ed.mods = m
                        e.accepted = true
                    }
                    MouseArea { anchors.fill: parent; onClicked: capture.forceActiveFocus() }
                }
                Text { anchors.centerIn: parent; text: ed.key ? page.chipName(ed.key) : "press a key"; color: ed.key ? Theme.fg : Theme.dim
                       font.family: Theme.font; font.pixelSize: 11; font.bold: ed.key !== "" }
            }
        }

        // Clash warning: the key already does something else.
        Text {
            readonly property var clash: page.binds.find(b => b.key === ed.combo && b.key !== ed.oldKey)
            visible: ed.key !== "" && clash !== undefined
            text: clash ? "Already used by \"" + page.label(clash.action) + "\": saving moves it here." : ""
            color: Theme.red; font.family: Theme.font; font.pixelSize: 10
        }

        RowLayout {
            spacing: 8
            SettingsButton {
                label: "Save"; selected: true
                onClicked: {
                    if (!ed.key || !ed.action) { page.message = !ed.action ? "Pick an action first" : "Press a key first"; return }
                    page.run(["nateli-keybinds", "set", ed.combo, ed.action].concat(ed.oldKey ? [ed.oldKey] : []))
                }
            }
            SettingsButton { visible: ed.oldKey !== ""; label: "Remove"; onClicked: page.run(["nateli-keybinds", "unset", ed.oldKey]) }
            SettingsButton { label: "Cancel"; onClicked: page.editing = "" }
        }
    }

    // --- top: search, add, reset ---
    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        Rectangle {
            Layout.fillWidth: true; implicitHeight: 34; radius: 8
            color: Theme.bgAlt; border.color: Theme.border
            Text { anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter } text: "󰍉"; color: Theme.dim; font.family: Theme.font; font.pixelSize: 13 }
            TextInput {
                id: search
                anchors { fill: parent; leftMargin: 32; rightMargin: 10 }
                verticalAlignment: TextInput.AlignVCenter
                color: Theme.fg; font.family: Theme.font; font.pixelSize: Theme.fontSize
                selectByMouse: true
                Text { visible: !parent.text; text: "Search shortcuts"; color: Theme.dim; font: parent.font; anchors.verticalCenter: parent.verticalCenter }
            }
        }
        SettingsButton { label: "Add shortcut"; selected: true; onClicked: page.editing = "+" }
        SettingsButton { label: "Reset all"; onClicked: page.run(["nateli-keybinds", "reset"]) }
    }

    Rectangle {
        visible: page.editing === "+"
        Layout.fillWidth: true
        implicitHeight: addEd.implicitHeight + 28
        radius: 12
        color: Theme.bgAlt; border.color: Theme.accent
        Loader { id: addEd; active: page.editing === "+"; anchors { fill: parent; margins: 14 }
                 sourceComponent: Component { Editor {} } }
    }

    // --- grouped list ---
    Flickable {
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        contentHeight: groupsCol.implicitHeight
        boundsBehavior: Flickable.StopAtBounds
        ColumnLayout {
            id: groupsCol
            width: parent.width
            spacing: 18
            Repeater {
                model: page.groups
                ColumnLayout {
                    id: grp
                    required property string modelData
                    readonly property var rows: page.binds.filter(b => page.group(b.action) === modelData && page.shown(b))
                    visible: rows.length > 0
                    Layout.fillWidth: true
                    spacing: 0
                    Text { Layout.bottomMargin: 6; text: grp.modelData.toUpperCase(); color: Theme.dim; font.family: Theme.font; font.pixelSize: 10; font.bold: true; font.letterSpacing: 2 }
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: rowsCol.implicitHeight
                        radius: 12
                        color: Theme.bgAlt
                        clip: true
                        ColumnLayout {
                            id: rowsCol
                            width: parent.width
                            spacing: 0
                            Repeater {
                                model: grp.rows
                                Rectangle {
                                    id: row
                                    required property var modelData
                                    required property int index
                                    readonly property bool open: page.editing === modelData.key
                                    Layout.fillWidth: true
                                    implicitHeight: open ? rowEd.implicitHeight + 64 : 44
                                    color: rowMouse.containsMouse && !open ? Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.04) : "transparent"
                                    Rectangle { visible: row.index > 0; width: parent.width - 28; x: 14; height: 1; color: Theme.border }
                                    MouseArea { id: rowMouse; anchors.fill: parent; hoverEnabled: true; enabled: !row.open; onClicked: page.editing = row.modelData.key }
                                    RowLayout {
                                        anchors { left: parent.left; right: parent.right; top: parent.top; leftMargin: 14; rightMargin: 14 }
                                        height: 44
                                        Text { Layout.fillWidth: true; text: page.label(row.modelData.action); color: Theme.fg; font.family: Theme.font; font.pixelSize: Theme.fontSize; elide: Text.ElideRight }
                                        Chips { combo: row.modelData.key }
                                    }
                                    Loader {
                                        id: rowEd
                                        active: row.open
                                        anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: 50; leftMargin: 14; rightMargin: 14 }
                                        sourceComponent: Component { Editor { oldKey: row.modelData.key; action: row.modelData.action } }
                                    }
                                }
                            }
                        }
                    }
                }
            }
            Text {
                visible: page.binds.length > 0 && !page.binds.some(b => page.shown(b))
                text: "No shortcut matches \"" + search.text + "\""
                color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize
            }
            Text {
                Layout.topMargin: 6
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                text: "Saved in " + page.file + " (you can edit it by hand too, then run nateli-keybinds apply)."
                color: Theme.dim; font.family: Theme.font; font.pixelSize: 10
            }
        }
    }
}
