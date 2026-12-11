import QtQuick
import QtQuick.Layouts
import Quickshell.Io

// Extras: optional packs from `nateli-ctl extras` (nothing is preinstalled). Asks for the password each time.
SettingsPage {
    id: page
    title: "Extras"
    property var packState: ({})  // pack -> "installed" | "available"
    property string busy: ""      // pack being installed or removed
    readonly property var groups: [
        { name: "Apps and tools", packs: [
            { id: "gaming", name: "Gaming", desc: "Steam, Lutris, ProtonPlus, GameMode, MangoHud, gamescope, 32-bit drivers" },
            { id: "browsers", name: "Browsers", desc: "Helium, Zen, Firefox and Chromium" },
            { id: "flatpak", name: "Flatpak", desc: "Flatpak with Flathub, for apps Void doesn't package" },
            { id: "terminal", name: "Terminal extras", desc: "fish shell, starship prompt, fastfetch" },
            { id: "printing", name: "Printing", desc: "Printer drivers and setup (CUPS); the print service starts with it" },
            { id: "firmware", name: "Firmware updates", desc: "fwupd: BIOS, SSD and dock updates; runs only when used" } ] },
        { name: "More environments", packs: [
            { id: "driftwm", name: "driftwm", desc: "Infinite canvas window manager" },
            { id: "river", name: "River", desc: "Dynamic tiling window manager" },
            { id: "sway", name: "Sway", desc: "i3-style tiling window manager" },
            { id: "niri", name: "Niri", desc: "Scrollable tiling window manager" },
            { id: "xfce", name: "XFCE", desc: "Light, classic desktop" },
            { id: "lxqt", name: "LXQt", desc: "Light Qt desktop" },
            { id: "cinnamon", name: "Cinnamon", desc: "Classic taskbar and menu" },
            { id: "kde", name: "KDE Plasma", desc: "Full-featured desktop" } ] }
    ]

    Process {
        id: list
        command: ["nateli-ctl", "extras", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = ({})
                for (const line of text.split("\n")) {
                    const at = line.indexOf("=")
                    if (at > 0) out[line.slice(0, at)] = line.slice(at + 1)
                }
                page.packState = out
            }
        }
    }
    Component.onCompleted: list.running = true
    onMessageChanged: if (message !== "Applying…") { busy = ""; list.running = true }

    Text {
        Layout.fillWidth: true
        wrapMode: Text.WordWrap
        text: "Nothing here is installed unless you add it. Installing downloads the packages, so it can take a few minutes. New environments show up on the login screen."
        color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize
    }

    Flickable {
        Layout.fillWidth: true
        Layout.fillHeight: true
        contentHeight: col.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        ColumnLayout {
            id: col
            width: parent.width
            spacing: 18
            Repeater {
                model: page.groups
                ColumnLayout {
                    id: grp
                    required property var modelData
                    Layout.fillWidth: true
                    spacing: 0
                    Text { Layout.bottomMargin: 6; text: grp.modelData.name.toUpperCase(); color: Theme.dim; font.family: Theme.font; font.pixelSize: 10; font.bold: true; font.letterSpacing: 2 }
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: rows.implicitHeight
                        radius: 12 * Theme.round
                        color: Theme.bgAlt
                        ColumnLayout {
                            id: rows
                            width: parent.width
                            spacing: 0
                            Repeater {
                                model: grp.modelData.packs
                                Item {
                                    id: row
                                    required property var modelData
                                    required property int index
                                    readonly property bool installed: page.packState[modelData.id] === "installed"
                                    readonly property bool working: page.busy === modelData.id
                                    Layout.fillWidth: true
                                    implicitHeight: 58
                                    Rectangle { visible: row.index > 0; width: parent.width - 28; x: 14; height: 1; color: Theme.border }
                                    ColumnLayout {
                                        anchors { left: parent.left; leftMargin: 14; right: btn.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                                        spacing: 2
                                        Text { text: row.modelData.name + (row.installed ? "  · installed" : ""); color: Theme.fg; font.family: Theme.font; font.pixelSize: Theme.fontSize; font.bold: true }
                                        Text { Layout.fillWidth: true; text: row.modelData.desc; color: Theme.dim; font.family: Theme.font; font.pixelSize: 11; elide: Text.ElideRight }
                                    }
                                    SettingsButton {
                                        id: btn
                                        anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
                                        label: row.working ? (row.installed ? "Removing…" : "Installing…") : row.installed ? "Remove" : "Install"
                                        selected: !row.installed
                                        enabled: page.busy === ""
                                        onClicked: {
                                            page.busy = row.modelData.id
                                            page.run(["nateli-ctl", "extras", row.installed ? "remove" : "install", row.modelData.id])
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
}
