import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

// Keys for River, Sway, Niri and driftwm, from ~/.config/nateli/keybinds.conf (nateli-keybinds).
SettingsPage {
    id: page
    title: "Keybinds"
    property var binds: []    // [{key, action}]
    readonly property string file: Quickshell.env("HOME") + "/.config/nateli/keybinds.conf"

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
    // The user file only exists after the first reset/edit; create it from the defaults first.
    Process {
        id: ensureFile
        command: ["nateli-keybinds", "reset"]
        onExited: Quickshell.execDetached(["nateli-terminal", "-e", Quickshell.env("EDITOR") || "nano", page.file])
    }
    Process {
        id: checkFile
        command: ["test", "-e", page.file]
        onExited: exitCode => exitCode === 0
            ? Quickshell.execDetached(["nateli-terminal", "-e", Quickshell.env("EDITOR") || "nano", page.file])
            : ensureFile.running = true
    }
    Component.onCompleted: list.running = true
    onMessageChanged: if (message === "") list.running = true

    Text {
        Layout.fillWidth: true
        wrapMode: Text.WordWrap
        text: "One line per key, like  super+return = terminal . Edit, save, then Apply: every window manager gets the new keys."
        color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize
    }
    RowLayout {
        SettingsButton { label: "Edit"; onClicked: checkFile.running = true }
        SettingsButton { label: "Apply"; onClicked: page.run(["nateli-keybinds", "apply"]) }
        SettingsButton { label: "Reset to defaults"; onClicked: page.run(["nateli-keybinds", "reset"]) }
    }
    ListView {
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        model: page.binds
        delegate: RowLayout {
            required property var modelData
            width: ListView.view.width
            Text { Layout.preferredWidth: 220; text: modelData.key; color: Theme.fg; font.family: Theme.font; font.pixelSize: Theme.fontSize }
            Text { Layout.fillWidth: true; text: modelData.action; color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
        }
    }
}
