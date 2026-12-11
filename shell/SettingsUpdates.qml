import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

// Updates: what is waiting (xbps-install -Mun, no root needed), and a button that runs nateli-update in a terminal.
SettingsPage {
    id: page
    title: "Updates"
    property var updates: []     // ["name-version", ...]
    property bool checking: false

    Process {
        id: check
        // -M: package lists in memory only, -u: updates, -n: dry run. Lines: "name-version update arch repo ..."
        command: ["xbps-install", "-Mun"]
        stdout: StdioCollector {
            onStreamFinished: {
                page.updates = text.split("\n").map(l => l.trim().split(/\s+/)).filter(f => f[1] === "update").map(f => f[0])
                page.checking = false
            }
        }
        onExited: code => { if (code !== 0) page.checking = false }
    }
    function recheck() { checking = true; check.running = true }
    Component.onCompleted: recheck()

    Text {
        Layout.fillWidth: true
        wrapMode: Text.WordWrap
        text: "Updating takes a snapshot first on Btrfs installs, so you can go back from the boot menu if something breaks. It opens in a terminal and asks for your password."
        color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize
    }

    RowLayout {
        spacing: 10
        Text {
            text: page.checking ? "Checking…" : page.updates.length === 0 ? "Everything is up to date." : page.updates.length + " update" + (page.updates.length === 1 ? "" : "s") + " waiting"
            color: Theme.fg; font.family: Theme.font; font.pixelSize: Theme.fontSize; font.bold: true
        }
        SettingsButton { label: "Check again"; enabled: !page.checking; onClicked: page.recheck() }
        SettingsButton {
            visible: page.updates.length > 0
            label: "Update now"; selected: true
            onClicked: Quickshell.execDetached(["nateli-terminal", "-e", "nateli-update"])
        }
    }

    Flickable {
        Layout.fillWidth: true
        Layout.fillHeight: true
        contentHeight: list.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        Flow {
            id: list
            width: parent.width
            spacing: 6
            Repeater {
                model: page.updates
                Rectangle {
                    required property string modelData
                    width: name.implicitWidth + 16; height: 24; radius: 6 * Theme.round
                    color: Theme.bgAlt
                    Text { id: name; anchors.centerIn: parent; text: parent.modelData; color: Theme.dim; font.family: Theme.font; font.pixelSize: 10 }
                }
            }
        }
    }
}
