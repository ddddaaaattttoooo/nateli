import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

// Keys for River, Sway, Niri and driftwm, from ~/.config/nateli/keybinds.conf (nateli-keybinds).
// Grouped and searchable; click a shortcut to change or remove it, "Add shortcut" for a new one.
// Every change is checked and applied to all window managers by `nateli-keybinds set/unset`.
SettingsPage {
    id: page
    title: I18n.t("Keybinds")
    property var binds: []      // [{key, action}]
    property var actions: []    // every action nateli-keybinds knows
    property string editing: "" // key of the row being edited, "+" while adding
    readonly property string file: Quickshell.env("HOME") + "/.config/nateli/keybinds.conf"

    function shown(b) {
        const q = search.text.toLowerCase().trim()
        return !q || KeyNames.label(b.action).toLowerCase().includes(q) || b.key.includes(q) || b.action.includes(q)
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
            Text { textFormat: Text.PlainText; text: ed.action ? I18n.t("Does: ") + KeyNames.label(ed.action) : I18n.t("What should it do?"); color: Theme.fg; font.family: Theme.font; font.pixelSize: 11; font.bold: true }
            Rectangle {
                visible: !ed.action
                Layout.fillWidth: true; implicitHeight: 30; radius: 6 * Theme.round
                color: Theme.bg; border.color: Theme.border
                TextInput {
                    id: actionSearch
                    anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                    verticalAlignment: TextInput.AlignVCenter
                    color: Theme.fg; font.family: Theme.font; font.pixelSize: 11
                    Text { textFormat: Text.PlainText; visible: !parent.text; text: I18n.t("Search actions"); color: Theme.dim; font: parent.font; anchors.verticalCenter: parent.verticalCenter }
                }
            }
            Flow {
                visible: !ed.action
                Layout.fillWidth: true
                spacing: 6
                Repeater {
                    model: page.actions.filter(a => { const q = actionSearch.text.toLowerCase(); return !q || KeyNames.label(a).toLowerCase().includes(q) || a.includes(q) }).slice(0, 16)
                    SettingsButton { required property string modelData; label: KeyNames.label(modelData); onClicked: { ed.action = modelData; capture.forceActiveFocus() } }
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
                    label: KeyNames.chipName(modelData)
                    selected: ed.mods.includes(modelData)
                    onClicked: { ed.toggle(modelData); capture.forceActiveFocus() }
                }
            }
            Text { textFormat: Text.PlainText; text: "+"; color: Theme.dim; font.family: Theme.font }
            Rectangle {
                implicitWidth: 150; implicitHeight: 34; radius: 6 * Theme.round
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
                Text { textFormat: Text.PlainText; anchors.centerIn: parent; text: ed.key ? KeyNames.chipName(ed.key) : I18n.t("press a key"); color: ed.key ? Theme.fg : Theme.dim
                       font.family: Theme.font; font.pixelSize: 11; font.bold: ed.key !== "" }
            }
        }

        // Clash warning: the key already does something else.
        Text {
            textFormat: Text.PlainText
            readonly property var clash: page.binds.find(b => b.key === ed.combo && b.key !== ed.oldKey)
            visible: ed.key !== "" && clash !== undefined
            text: clash ? I18n.t("Already used by \"") + KeyNames.label(clash.action) + I18n.t("\": saving moves it here.") : ""
            color: Theme.red; font.family: Theme.font; font.pixelSize: 10
        }

        RowLayout {
            spacing: 8
            SettingsButton {
                label: I18n.t("Save"); selected: true
                onClicked: {
                    if (!ed.key || !ed.action) { page.message = !ed.action ? I18n.t("Pick an action first") : I18n.t("Press a key first"); return }
                    page.run(["nateli-keybinds", "set", ed.combo, ed.action].concat(ed.oldKey ? [ed.oldKey] : []))
                }
            }
            SettingsButton { visible: ed.oldKey !== ""; label: I18n.t("Remove"); onClicked: page.run(["nateli-keybinds", "unset", ed.oldKey]) }
            SettingsButton { label: I18n.t("Cancel"); onClicked: page.editing = "" }
        }
    }

    // --- top: search, add, reset ---
    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        Rectangle {
            Layout.fillWidth: true; implicitHeight: 34; radius: 8 * Theme.round
            color: Theme.bgAlt; border.color: Theme.border
            Text { textFormat: Text.PlainText; anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter } text: "󰍉"; color: Theme.dim; font.family: Theme.font; font.pixelSize: 13 }
            TextInput {
                id: search
                anchors { fill: parent; leftMargin: 32; rightMargin: 10 }
                verticalAlignment: TextInput.AlignVCenter
                color: Theme.fg; font.family: Theme.font; font.pixelSize: Theme.fontSize
                selectByMouse: true
                Text { textFormat: Text.PlainText; visible: !parent.text; text: I18n.t("Search shortcuts"); color: Theme.dim; font: parent.font; anchors.verticalCenter: parent.verticalCenter }
            }
        }
        SettingsButton { label: I18n.t("Add shortcut"); selected: true; onClicked: page.editing = "+" }
        SettingsButton { label: I18n.t("Reset all"); onClicked: page.run(["nateli-keybinds", "reset"]) }
    }

    Rectangle {
        visible: page.editing === "+"
        Layout.fillWidth: true
        implicitHeight: addEd.implicitHeight + 28
        radius: 12 * Theme.round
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
                model: KeyNames.groups
                ColumnLayout {
                    id: grp
                    required property string modelData
                    readonly property var rows: page.binds.filter(b => KeyNames.group(b.action) === modelData && page.shown(b))
                    visible: rows.length > 0
                    Layout.fillWidth: true
                    spacing: 0
                    Text { textFormat: Text.PlainText; Layout.bottomMargin: 6; text: I18n.caps(grp.modelData); color: Theme.dim; font.family: Theme.font; font.pixelSize: 10; font.bold: true; font.letterSpacing: 2 }
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: rowsCol.implicitHeight
                        radius: 12 * Theme.round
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
                                        Text { textFormat: Text.PlainText; Layout.fillWidth: true; text: KeyNames.label(row.modelData.action); color: Theme.fg; font.family: Theme.font; font.pixelSize: Theme.fontSize; elide: Text.ElideRight }
                                        KeyChips { combo: row.modelData.key }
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
                textFormat: Text.PlainText
                visible: page.binds.length > 0 && !page.binds.some(b => page.shown(b))
                text: I18n.t("No shortcut matches \"") + search.text + "\""
                color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize
            }
            Text {
                textFormat: Text.PlainText
                Layout.topMargin: 6
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                text: I18n.t("Saved in ") + page.file + I18n.t(" (you can edit it by hand too, then run nateli-keybinds apply).")
                color: Theme.dim; font.family: Theme.font; font.pixelSize: 10
            }
        }
    }
}
