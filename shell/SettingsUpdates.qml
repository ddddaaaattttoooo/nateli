import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

// Updates: what is waiting (xbps-install -Mun, no root needed), and a button that runs nateli-update in a terminal.
SettingsPage {
    id: page
    title: I18n.t("Updates")
    property var updates: []     // ["name-version", ...]
    property bool checking: false

    Process {
        id: check
        // -M: package lists in memory only, -u: updates, -n: dry run. Lines: "name-version update arch repo ..."
        // Flatpak apps with updates follow as "app.id update flatpak".
        command: ["sh", "-c", "xbps-install -Mun; r=$?; command -v flatpak >/dev/null && flatpak remote-ls --updates --columns=application 2>/dev/null | sed 's/$/ update flatpak/'; exit $r"]
        stdout: StdioCollector {
            onStreamFinished: {
                page.updates = text.split("\n").map(l => l.trim().split(/\s+/)).filter(f => f[1] === "update").map(f => f[2] === "flatpak" ? f[0] + " (Flatpak)" : f[0])
                page.checking = false
            }
        }
        onExited: code => { if (code !== 0) page.checking = false }
    }
    function recheck() { checking = true; check.running = true }
    Component.onCompleted: { recheck(); fwCheck.running = true }

    // Firmware (only with the "Firmware updates" extra, fwupd): updates run in a terminal.
    property bool fwupd: false
    Process {
        id: fwCheck
        command: ["sh", "-c", "command -v fwupdmgr"]
        onExited: code => page.fwupd = code === 0
    }

    Text {
        textFormat: Text.PlainText
        Layout.fillWidth: true
        wrapMode: Text.WordWrap
        text: I18n.t("Updating takes a snapshot first on Btrfs installs, so you can go back from the boot menu if something breaks. It opens in a terminal and asks for your password.")
        color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize
    }

    RowLayout {
        spacing: 10
        Text {
            textFormat: Text.PlainText
            text: page.checking ? I18n.t("Checking…") : page.updates.length === 0 ? I18n.t("Everything is up to date.") : page.updates.length + I18n.t(" update") + (page.updates.length === 1 ? "" : "s") + I18n.t(" waiting")
            color: Theme.fg; font.family: Theme.font; font.pixelSize: Theme.fontSize; font.bold: true
        }
        SettingsButton { label: I18n.t("Check again"); enabled: !page.checking; onClicked: page.recheck() }
        SettingsButton {
            visible: page.updates.length > 0
            label: I18n.t("Update now"); selected: true
            onClicked: Quickshell.execDetached(["nateli-terminal", "-e", "nateli-update"])
        }
    }

    // "Updates available" notifications (nateli-update-notify); the file switches them off.
    property bool notifyOff: false
    readonly property string notifyFile: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/nateli/no-update-notify"
    Process { running: true; command: ["test", "-e", page.notifyFile]; onExited: code => page.notifyOff = code === 0 }
    RowLayout {
        Layout.fillWidth: true
        spacing: 10
        Text { textFormat: Text.PlainText; text: I18n.t("Tell me when updates are available"); color: Theme.fg; font.family: Theme.font; font.pixelSize: Theme.fontSize }
        Flow {
            Layout.fillWidth: true
            spacing: 8
            SettingsButton { label: I18n.t("Off"); selected: page.notifyOff; onClicked: { Quickshell.execDetached(["sh", "-c", "mkdir -p \"${1%/*}\" && : > \"$1\"", "sh", page.notifyFile]); page.notifyOff = true } }
            SettingsButton { label: I18n.t("On"); selected: !page.notifyOff; onClicked: { Quickshell.execDetached(["rm", "-f", page.notifyFile]); page.notifyOff = false } }
        }
    }

    RowLayout {
        visible: page.fwupd
        spacing: 10
        Text {
            textFormat: Text.PlainText
            text: I18n.t("Firmware (BIOS, SSD, docks)")
            color: Theme.fg; font.family: Theme.font; font.pixelSize: Theme.fontSize
        }
        SettingsButton {
            label: I18n.t("Check firmware")
            onClicked: Quickshell.execDetached(["nateli-terminal", "-e", "sh", "-c",
                "fwupdmgr refresh --force; fwupdmgr update; echo; read -p 'Press Enter to close' x"])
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
                    Text { textFormat: Text.PlainText; id: name; anchors.centerIn: parent; text: parent.modelData; color: Theme.dim; font.family: Theme.font; font.pixelSize: 10 }
                }
            }
        }
    }
}
