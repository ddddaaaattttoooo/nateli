import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

Window {
    id: window
    width: 1000
    height: 680
    minimumWidth: 780
    minimumHeight: 520
    visible: true
    color: Theme.bg
    title: "Nateli Settings"

    // -1 = home (tile grid)
    property int selectedIndex: -1
    Component.onCompleted: {
        const i = pages.findIndex(p => p.name === ShellState.settingsPage)
        if (i >= 0) selectedIndex = i
        ShellState.settingsPage = ""
    }
    // true in the standalone app (desktops): hide pages that only make sense on the window managers
    property bool nateliOnly: false
    // Snapshots exist only on Btrfs installs.
    property bool btrfs: false
    readonly property var pages: allPages.filter(p => !(nateliOnly && p.wmOnly) && !(p.btrfsOnly && !btrfs))
    readonly property var allPages: [
        {name: "Themes", desc: "Colors, make your own", source: "SettingsThemes.qml"},
        {name: "Look", desc: "Wallpaper, bar, gaps, borders", source: "SettingsLook.qml", wmOnly: true},
        {name: "Bar and dock", desc: "Bar items and order, auto-hide, dock, weather", source: "SettingsBar.qml", wmOnly: true},
        {name: "Displays", desc: "Resolution, scale, arrangement", source: "SettingsDisplays.qml", wmOnly: true},
        {name: "Keybinds", desc: "Keyboard shortcuts", source: "SettingsKeybinds.qml", wmOnly: true},
        {name: "Keyboard and mouse", desc: "Layouts, key repeat, touchpad, pointer speed", source: "SettingsInput.qml", wmOnly: true},
        {name: "Screen and sleep", desc: "Lock, screen off, sleep timers", source: "SettingsIdle.qml", wmOnly: true},
        {name: "Network", desc: "Wi-Fi, saved networks", source: "SettingsNetwork.qml", wmOnly: true},
        {name: "Bluetooth", desc: "Pair and connect devices", source: "SettingsBluetooth.qml", wmOnly: true},
        {name: "Sound", desc: "Output, input, volume", source: "SettingsSound.qml", wmOnly: true},
        {name: "Notifications", desc: "Do not disturb, popup time, history", source: "SettingsNotifications.qml", wmOnly: true},
        {name: "Default apps", desc: "Browser, folders, pictures, videos", source: "SettingsDefaults.qml", wmOnly: true},
        {name: "Language and input", desc: "System language, input methods", source: "SettingsLanguage.qml"},
        {name: "Updates", desc: "What is waiting, update now", source: "SettingsUpdates.qml"},
        {name: "Extras", desc: "Gaming, browsers, Flatpak, more desktops", source: "SettingsExtras.qml"},
        {name: "Performance", desc: "Power profile, scheduler, services", source: "SettingsPerformance.qml"},
        {name: "Kernel", desc: "Default kernel and fallback", source: "SettingsKernel.qml"},
        {name: "Boot", desc: "Menu timeout, kernel options", source: "SettingsBoot.qml"},
        {name: "Snapshots", desc: "Restore points before updates", source: "SettingsSnapshots.qml", btrfsOnly: true},
        {name: "Health", desc: "Quick check of the system", source: "SettingsHealth.qml"},
        {name: "Toggles", desc: "Night light, desktop widgets, sudo", source: "SettingsToggles.qml"},
        {name: "About", desc: "Version", source: "SettingsAbout.qml"}
    ]
    Process {
        running: true
        command: ["findmnt", "-no", "FSTYPE", "/"]
        stdout: StdioCollector { onStreamFinished: window.btrfs = text.trim() === "btrfs" }
    }

    RowLayout {
        anchors.fill: parent
        spacing: 0
        Rectangle {
            Layout.preferredWidth: 230
            Layout.fillHeight: true
            color: Theme.bgAlt
            border.color: Theme.border
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 14
                spacing: 10
                RowLayout {
                    Layout.fillWidth: true
                    Text { Layout.fillWidth: true; text: "Settings"; color: Theme.fg; font.family: Theme.font; font.pixelSize: 18; font.bold: true }
                    Text {
                        text: "×"; color: Theme.dim; font.family: Theme.font; font.pixelSize: 20
                        MouseArea { anchors.fill: parent; onClicked: window.close() }
                    }
                }
                Rectangle {
                    Layout.fillWidth: true
                    height: 36
                    radius: 4 * Theme.round
                    color: window.selectedIndex === -1 ? Theme.bg : "transparent"
                    Text { anchors.left: parent.left; anchors.leftMargin: 10; anchors.verticalCenter: parent.verticalCenter; text: "Home"; color: window.selectedIndex === -1 ? Theme.fg : Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                    MouseArea { anchors.fill: parent; onClicked: window.selectedIndex = -1 }
                }
                ListView {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    model: window.pages
                    spacing: 3
                    delegate: Rectangle {
                        required property int index
                        required property var modelData
                        width: ListView.view.width
                        height: 36
                        radius: 4 * Theme.round
                        color: window.selectedIndex === index ? Theme.bg : "transparent"
                        Text { anchors.left: parent.left; anchors.leftMargin: 10; anchors.verticalCenter: parent.verticalCenter; text: modelData.name; color: window.selectedIndex === index ? Theme.fg : Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                        MouseArea { anchors.fill: parent; onClicked: window.selectedIndex = index }
                    }
                }
            }
        }
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Loader {
                id: pageLoader
                anchors.fill: parent
                anchors.margins: 28
                active: window.selectedIndex >= 0
                source: active ? window.pages[window.selectedIndex].source : ""
                onLoaded: if (item && item.pageTitle !== undefined) item.pageTitle = window.pages[window.selectedIndex].name
            }
            // Home: one tile per page.
            Flickable {
                anchors.fill: parent
                anchors.margins: 28
                visible: window.selectedIndex === -1
                contentHeight: home.implicitHeight
                clip: true
                ColumnLayout {
                    id: home
                    width: parent.width
                    spacing: 18
                    Text { text: "Nateli Settings"; color: Theme.fg; font.family: Theme.font; font.pixelSize: 24; font.bold: true }
                    GridLayout {
                        Layout.fillWidth: true
                        columns: Math.max(1, Math.floor(width / 230))
                        columnSpacing: 12
                        rowSpacing: 12
                        Repeater {
                            model: window.pages
                            Rectangle {
                                required property int index
                                required property var modelData
                                Layout.fillWidth: true
                                Layout.preferredHeight: 84
                                radius: 6 * Theme.round
                                color: tileMouse.containsMouse ? Theme.bgAlt : Theme.bg
                                border.color: Theme.border
                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 4
                                    Text { text: modelData.name; color: Theme.fg; font.family: Theme.font; font.pixelSize: 15; font.bold: true }
                                    Text { Layout.fillWidth: true; text: modelData.desc; color: Theme.dim; elide: Text.ElideRight; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                                }
                                MouseArea { id: tileMouse; anchors.fill: parent; hoverEnabled: true; onClicked: window.selectedIndex = index }
                            }
                        }
                    }
                }
            }
        }
    }
}
