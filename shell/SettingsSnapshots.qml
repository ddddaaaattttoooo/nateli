import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

SettingsPage {
    id: page
    title: I18n.t("Snapshots")
    property var snaps: []
    property string error: ""
    property var pendingCmd: []
    property int confirm: -1
    property int restoreAsk: -1   // snapshot whose restore waits for Yes
    property bool restored: false
    property var listCmd: ["nateli-ctl", "snapshots", "list"]
    property bool homeOn: false
    property string homeError: ""

    function parse(txt) {
        const rows = []
        for (const line of txt.split("\n")) {
            // Snapper draws the table with | or │ depending on version and locale.
            const m = line.match(/^\s*(\d+)\s*[|│]/)
            if (!m) continue
            const f = line.split(/[|│]/).map(s => s.trim())
            if (f.length < 7) continue
            if (f[6] === "current") continue
            rows.push({
                number: parseInt(m[1]),
                date: f[3],
                cleanup: f[5],
                desc: f[6]
            })
        }
        return rows
    }

    function act(args) {
        if (action.running) return
        pendingCmd = args
        error = ""
        action.running = true
    }

    Process {
        id: list
        running: true
        command: page.listCmd
        stdout: StdioCollector { onStreamFinished: page.snaps = page.parse(text) }
        stderr: StdioCollector { id: listErr }
        onExited: exitCode => {
            page.error = exitCode === 0 ? "" : (listErr.text.trim() || I18n.t("Could not list snapshots (exit code ") + exitCode + ")")
        }
    }
    Process {
        id: action
        command: page.pendingCmd
        // Create and delete print the list afterwards (they already ran as admin).
        stdout: StdioCollector { onStreamFinished: {
            if (/[|│]/.test(text)) page.snaps = page.parse(text)
            if (text.indexOf("Restart to use snapshot") >= 0) page.restored = true
        } }
        stderr: StdioCollector { id: actionErr }
        onExited: exitCode => {
            page.error = exitCode === 0 ? "" : (actionErr.text.trim() || "Failed (exit code " + exitCode + ")")
            page.confirm = -1
            page.restoreAsk = -1
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 34
            radius: 4 * Theme.round
            color: Theme.bgAlt
            border.color: desc.activeFocus ? Theme.fg : Theme.border
            TextInput {
                id: desc
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 10
                verticalAlignment: TextInput.AlignVCenter
                color: Theme.fg
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
                clip: true
                selectByMouse: true
                onAccepted: create()
            }
            Text {
                textFormat: Text.PlainText
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.leftMargin: 10
                visible: desc.text.length === 0
                text: I18n.t("What are you about to change?")
                color: Theme.dim
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
            }
        }
        SettingsButton {
            label: I18n.t("Create snapshot")
            onClicked: page.create()
        }
        SettingsButton {
            label: I18n.t("Refresh")
            onClicked: {
                page.listCmd = ["nateli-ctl", "snapshots", "refresh"]
                list.running = true
            }
        }
    }
    function create() {
        if (desc.text.trim().length === 0) {
            page.error = I18n.t("Write a description first.")
            return
        }
        page.act(["nateli-ctl", "snapshots", "create", desc.text])
        desc.text = ""
    }
    Text {
        textFormat: Text.PlainText
        visible: page.restored || action.running && page.pendingCmd[2] === "restore"
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        text: page.restored ? I18n.t("Restored. Restart the PC to use it; the system from before is kept once, and your files in /home were not touched.") : I18n.t("Restoring…")
        color: Theme.fg
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
    }
    Text {
        textFormat: Text.PlainText
        visible: page.error.length > 0
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        text: page.error
        color: Theme.dim
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
    }
    Text {
        textFormat: Text.PlainText
        visible: page.snaps.length === 0 && page.error.length === 0
        text: I18n.t("No snapshots yet. Snapshots let you undo system changes.")
        color: Theme.dim
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
    }
    ColumnLayout {
        Layout.fillWidth: true
        Layout.fillHeight: false   // layouts fill by default: an empty list pushed "Your files" down
        spacing: 6
        Repeater {
            model: page.snaps
            RowLayout {
                id: row
                required property var modelData
                Layout.fillWidth: true
                spacing: 10
                Text {
                    textFormat: Text.PlainText
                    Layout.preferredWidth: 40
                    text: "#" + row.modelData.number
                    color: Theme.fg
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                }
                Text {
                    textFormat: Text.PlainText
                    Layout.preferredWidth: 190
                    elide: Text.ElideRight
                    text: row.modelData.date
                    color: Theme.dim
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                }
                Text {
                    textFormat: Text.PlainText
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    text: row.modelData.desc.length > 0 ? row.modelData.desc : I18n.t("no description")
                    color: Theme.fg
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                }
                SettingsButton {
                    visible: page.confirm !== row.modelData.number && page.restoreAsk !== row.modelData.number
                    label: I18n.t("Restore")
                    onClicked: { page.confirm = -1; page.restoreAsk = row.modelData.number }
                }
                SettingsButton {
                    visible: page.confirm !== row.modelData.number && page.restoreAsk !== row.modelData.number
                    label: I18n.t("Delete")
                    onClicked: { page.restoreAsk = -1; page.confirm = row.modelData.number }
                }
                Text {
                    textFormat: Text.PlainText
                    visible: page.restoreAsk === row.modelData.number
                    text: I18n.t("Go back to #") + row.modelData.number + I18n.t("? Takes effect after a restart; /home stays.")
                    color: Theme.fg
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                }
                SettingsButton {
                    visible: page.restoreAsk === row.modelData.number
                    label: I18n.t("Yes, restore")
                    onClicked: page.act(["nateli-ctl", "snapshots", "restore", "" + row.modelData.number])
                }
                SettingsButton {
                    visible: page.restoreAsk === row.modelData.number
                    label: I18n.t("Cancel")
                    onClicked: page.restoreAsk = -1
                }
                Text {
                    textFormat: Text.PlainText
                    visible: page.confirm === row.modelData.number
                    text: I18n.t("Delete #") + row.modelData.number + "?"
                    color: Theme.fg
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                }
                SettingsButton {
                    visible: page.confirm === row.modelData.number
                    label: I18n.t("Yes, delete")
                    onClicked: page.act(["nateli-ctl", "snapshots", "delete", "" + row.modelData.number])
                }
                SettingsButton {
                    visible: page.confirm === row.modelData.number
                    label: I18n.t("Cancel")
                    onClicked: page.confirm = -1
                }
            }
        }
    }
    // Your files: a copy of /home every day, the last 7 kept (nateli-ctl snapshots home).
    Process {
        id: homeStatus
        running: true
        command: ["nateli-ctl", "snapshots", "home", "status"]
        stdout: StdioCollector { onStreamFinished: page.homeOn = text.indexOf("home=on") >= 0 }
    }
    Process {
        id: homeSet
        property string want: ""
        command: ["nateli-ctl", "snapshots", "home", want]
        stderr: StdioCollector { id: homeErr }
        onExited: exitCode => {
            page.homeError = exitCode === 0 ? "" : (homeErr.text.trim() || "Failed (exit code " + exitCode + ")")
            homeStatus.running = true
        }
    }
    Text {
        textFormat: Text.PlainText
        Layout.topMargin: 16
        text: I18n.t("Your files")
        color: Theme.fg
        font.family: Theme.font
        font.pixelSize: 15
    }
    Text {
        textFormat: Text.PlainText
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        text: I18n.t("A copy of /home every day, the last 7 kept, to get back a file you deleted or changed. Deleted files keep using disk space until their last copy is gone. Turning this off deletes the copies.")
        color: Theme.dim
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
    }
    RowLayout {
        Layout.fillHeight: false
        spacing: 8
        SettingsButton { label: I18n.t("Off"); selected: !page.homeOn; onClicked: if (page.homeOn && !homeSet.running) { homeSet.want = "off"; homeSet.running = true } }
        SettingsButton { label: I18n.t("On"); selected: page.homeOn; onClicked: if (!page.homeOn && !homeSet.running) { homeSet.want = "on"; homeSet.running = true } }
        SettingsButton {
            visible: page.homeOn
            label: I18n.t("Open copies")
            onClicked: Quickshell.execDetached(["xdg-open", "/home/.snapshots"])
        }
        Text {
            textFormat: Text.PlainText
            visible: homeSet.running
            text: I18n.t("Working…")
            color: Theme.dim
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
        }
    }
    Text {
        textFormat: Text.PlainText
        visible: page.homeError.length > 0
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        text: page.homeError
        color: Theme.dim
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
    }
    Item { Layout.fillHeight: true }   // keeps everything at the top
}
