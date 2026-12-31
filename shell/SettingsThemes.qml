import QtQuick
import QtQuick.Layouts
import Quickshell.Io

// Themes: pick one, or make your own from any theme (saved in ~/.local/share/nateli/themes by
// `nateli-theme save`, which checks every value). Works on every desktop nateli-theme supports.
SettingsPage {
    id: page
    title: I18n.t("Themes")
    readonly property var keys: [
        {k: "bg", n: I18n.t("Background")}, {k: "bg_alt", n: I18n.t("Surface")}, {k: "fg", n: I18n.t("Text")}, {k: "dim", n: I18n.t("Muted text")},
        {k: "border", n: I18n.t("Border")}, {k: "accent", n: I18n.t("Accent")}, {k: "red", n: I18n.t("Red")}, {k: "green", n: I18n.t("Green")},
        {k: "yellow", n: I18n.t("Yellow")}, {k: "blue", n: I18n.t("Blue")}, {k: "magenta", n: I18n.t("Magenta")}, {k: "cyan", n: I18n.t("Cyan")}
    ]
    property var colors: ({})       // key -> "#rrggbb", being edited
    property string baseId: ""
    property bool baseIsOwn: false
    readonly property string newId: nameInput.text.toLowerCase().replace(/[^a-z0-9]+/g, "-").replace(/^-|-$/g, "")
    function c(k) { return colors[k] || "#000000" }
    function setColor(k, v) { const o = Object.assign({}, colors); o[k] = v; colors = o }

    // Load a theme's colors into the editor.
    Process {
        id: load
        command: ["sh", "-c", "for d in \"${XDG_DATA_HOME:-$HOME/.local/share}/nateli/themes\" /usr/share/nateli/themes; do " +
                  "[ -f \"$d/$1.theme\" ] && { case $d in /usr/*) echo own=0 ;; *) echo own=1 ;; esac; exec cat \"$d/$1.theme\"; }; done", "sh", page.baseId]
        stdout: StdioCollector {
            onStreamFinished: {
                const o = ({})
                let name = page.baseId
                for (const line of text.split("\n")) {
                    const m = line.match(/^([a-z_]+)=(#[0-9A-Fa-f]{6})$/)
                    if (m) o[m[1]] = m[2].toLowerCase()
                    const nm = line.match(/^name="(.*)"$/)
                    if (nm) name = nm[1]
                    if (line === "own=1") page.baseIsOwn = true
                    if (line === "own=0") page.baseIsOwn = false
                }
                page.colors = o
                nameInput.text = page.baseIsOwn ? name : name.replace(/^Nateli /, "") + I18n.t(" Custom")
            }
        }
    }
    function loadBase(id) { if (!id) return; baseId = id; load.running = false; load.running = true }
    onMessageChanged: if (message === "") { picker.reload(); sunState.running = true }

    ThemePicker {
        id: picker
        Layout.fillWidth: true
        onCurrentChanged: page.loadBase(current)
    }

    // Follow the sun: light by day, the dark theme picked above at night (nateli-theme sun).
    property string sun: "off"
    Process {
        id: sunState
        running: true
        command: ["nateli-theme", "sun", "status"]
        stdout: StdioCollector { onStreamFinished: page.sun = text.trim() }
    }
    Text { textFormat: Text.PlainText; Layout.topMargin: 12; text: I18n.t("Follow the sun"); color: Theme.fg; font.family: Theme.font; font.pixelSize: 15 }
    Text {
        textFormat: Text.PlainText
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize
        text: I18n.t("Light theme from sunrise, your dark theme from sunset. ")
              + (ShellState.weatherPlace !== "" ? I18n.t("Sun times are calculated on this PC for:") + " " + ShellState.weatherPlace
                                                : I18n.t("No place set, so 07:00 to 19:00. Pick a place under Weather in Settings > Bar and dock."))
    }
    RowLayout {
        SettingsButton { label: I18n.t("On"); selected: page.sun === "on"; onClicked: page.run(["nateli-theme", "sun", "on"]) }
        SettingsButton { label: I18n.t("Off"); selected: page.sun === "off"; onClicked: page.run(["nateli-theme", "sun", "off"]) }
    }

    Text { textFormat: Text.PlainText; Layout.topMargin: 12; text: I18n.t("Make your own"); color: Theme.fg; font.family: Theme.font; font.pixelSize: 15 }
    Text {
        textFormat: Text.PlainText
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize
        text: I18n.t("Starts from the theme picked above. Type a color as #rrggbb. Save applies it everywhere.")
    }

    GridLayout {
        Layout.fillWidth: true
        columns: page.width < 640 ? 1 : 2   // narrow window: the preview goes under the colors
        columnSpacing: 20; rowSpacing: 12

        // Colors: swatch, name, hex field.
        GridLayout {
            Layout.alignment: Qt.AlignTop
            columns: 2
            columnSpacing: 18; rowSpacing: 6
            Repeater {
                model: page.keys
                RowLayout {
                    id: row
                    required property var modelData
                    spacing: 8
                    Rectangle { implicitWidth: 22; implicitHeight: 22; radius: 11 * Theme.round; color: page.c(row.modelData.k); border.color: Theme.border }
                    Text { textFormat: Text.PlainText; Layout.preferredWidth: 82; text: row.modelData.n; color: Theme.fg; font.family: Theme.font; font.pixelSize: 11 }
                    Rectangle {
                        implicitWidth: 76; implicitHeight: 26; radius: 4 * Theme.round
                        color: Theme.bgAlt; border.color: hex.acceptableInput ? Theme.border : Theme.red
                        TextInput {
                            id: hex
                            anchors { fill: parent; leftMargin: 8; rightMargin: 6 }
                            verticalAlignment: TextInput.AlignVCenter
                            color: Theme.fg; font.family: Theme.font; font.pixelSize: 11
                            selectByMouse: true
                            maximumLength: 7
                            validator: RegularExpressionValidator { regularExpression: /#[0-9A-Fa-f]{6}/ }
                            text: page.c(row.modelData.k)
                            onTextEdited: if (acceptableInput) page.setColor(row.modelData.k, text.toLowerCase())
                        }
                    }
                }
            }
        }

        // Live preview: a bar, a window with text, accent and the terminal colors.
        Rectangle {
            Layout.alignment: Qt.AlignTop
            Layout.fillWidth: true
            implicitHeight: 220
            radius: 10 * Theme.round
            color: page.c("bg")
            border.color: page.c("border")
            clip: true
            Rectangle {
                width: parent.width; height: 22; color: page.c("bg"); radius: 10 * Theme.round
                Text { textFormat: Text.PlainText; anchors.centerIn: parent; text: I18n.t("Thu 10 Dec  15:30"); font.family: Theme.font; font.pixelSize: 10; font.bold: true; color: page.c("fg") }
                Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: page.c("border") }
            }
            Rectangle {
                anchors { fill: parent; topMargin: 36; margins: 14 }
                radius: 8 * Theme.round
                color: page.c("bg_alt")
                border.color: page.c("border")
                Column {
                    anchors { fill: parent; margins: 12 }
                    spacing: 6
                    Text { textFormat: Text.PlainText; text: nameInput.text || I18n.t("My theme"); font.family: Theme.font; font.pixelSize: 13; font.bold: true; color: page.c("fg") }
                    Text { textFormat: Text.PlainText; text: I18n.t("Muted text looks like this"); font.family: Theme.font; font.pixelSize: 10; color: page.c("dim") }
                    Row {
                        spacing: 6
                        Rectangle { width: 64; height: 22; radius: 4 * Theme.round; color: page.c("accent")
                                    Text { textFormat: Text.PlainText; anchors.centerIn: parent; text: I18n.t("Button"); font.family: Theme.font; font.pixelSize: 10; color: page.c("bg") } }
                        Rectangle { width: 64; height: 22; radius: 4 * Theme.round; color: "transparent"; border.color: page.c("border")
                                    Text { textFormat: Text.PlainText; anchors.centerIn: parent; text: I18n.t("Cancel"); font.family: Theme.font; font.pixelSize: 10; color: page.c("fg") } }
                    }
                    Text { textFormat: Text.PlainText; text: I18n.t("$ fastfetch"); font.family: Theme.font; font.pixelSize: 10; color: page.c("green") }
                    Row {
                        spacing: 4
                        Repeater {
                            model: ["red", "green", "yellow", "blue", "magenta", "cyan"]
                            Rectangle { required property string modelData; width: 18; height: 10; radius: 2 * Theme.round; color: page.c(modelData) }
                        }
                    }
                }
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 10
        Text { textFormat: Text.PlainText; text: I18n.t("Name"); color: Theme.fg; font.family: Theme.font; font.pixelSize: 11 }
        Rectangle {
            Layout.fillWidth: true; Layout.maximumWidth: 220; implicitWidth: 220; implicitHeight: 30; radius: 4 * Theme.round
            color: Theme.bgAlt; border.color: Theme.border
            TextInput {
                id: nameInput
                anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                verticalAlignment: TextInput.AlignVCenter
                color: Theme.fg; font.family: Theme.font; font.pixelSize: Theme.fontSize
                selectByMouse: true
                maximumLength: 40
                validator: RegularExpressionValidator { regularExpression: /[A-Za-z0-9 ._-]{1,40}/ }
            }
        }
        SettingsButton {
            label: I18n.t("Save and use")
            selected: true
            onClicked: {
                if (!page.newId || page.keys.some(x => !/^#[0-9a-f]{6}$/.test(page.c(x.k)) || !page.colors[x.k])) { page.message = I18n.t("Give it a name and fill every color"); return }
                page.run(["sh", "-c", "nateli-theme save \"$@\" && nateli-theme set \"$1\"", "sh", page.newId, nameInput.text]
                         .concat(page.keys.map(x => page.c(x.k))))
            }
        }
        SettingsButton {
            visible: page.baseIsOwn
            label: I18n.t("Delete")
            onClicked: page.run(["nateli-theme", "remove", page.baseId])
        }
    }
    Item { Layout.fillHeight: true }
}
