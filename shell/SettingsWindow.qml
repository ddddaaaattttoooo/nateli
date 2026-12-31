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
    title: I18n.t("Nateli Settings")

    // -1 = home, the tile grid
    property int selectedIndex: -1
    property string wanted: ""
    Component.onCompleted: {
        wanted = ShellState.settingsPage
        const i = pages.findIndex(p => p.name === wanted)
        if (i >= 0) selectedIndex = i
        ShellState.settingsPage = ""
    }
    // Ctrl+Tab / Ctrl+Shift+Tab change page, Ctrl+Home goes to the list
    Shortcut { sequence: "Ctrl+Tab"; onActivated: window.selectedIndex = (window.selectedIndex + 1) % window.pages.length }
    Shortcut { sequence: "Ctrl+Shift+Tab"; onActivated: window.selectedIndex = window.selectedIndex <= 0 ? window.pages.length - 1 : window.selectedIndex - 1 }
    Shortcut { sequence: "Ctrl+Home"; onActivated: window.selectedIndex = -1 }
    // standalone app: hide pages that only make sense on window managers
    property bool nateliOnly: false
    // snapshots exist only on Btrfs
    property bool btrfs: false
    // simple view hides pages marked advanced; All shows everything
    readonly property var pages: allPages.filter(p => !(nateliOnly && p.wmOnly) && !(p.btrfsOnly && !btrfs) && !(ShellState.settingsSimple && p.advanced))
    readonly property var allPages: [
        {name: "Themes", desc: I18n.t("Colors, make your own"), source: "SettingsThemes.qml"},
        {name: "Wallpaper", desc: I18n.t("Pictures, slideshow, lock screen"), source: "SettingsWallpaper.qml"},
        {name: "Look", desc: nateliOnly ? I18n.t("Icons, cursor") : I18n.t("Bar, gaps, borders, icons"), source: "SettingsLook.qml"},
        {name: "Bar and dock", desc: I18n.t("Bar items and order, auto-hide, dock, weather"), source: "SettingsBar.qml", wmOnly: true},
        {name: "Displays", desc: I18n.t("Resolution, scale, arrangement"), source: "SettingsDisplays.qml", wmOnly: true},
        {name: "Keybinds", desc: I18n.t("Keyboard shortcuts"), source: "SettingsKeybinds.qml", wmOnly: true, advanced: true},
        {name: "Keyboard and mouse", desc: I18n.t("Layouts, key repeat, touchpad, pointer speed"), source: "SettingsInput.qml", wmOnly: true},
        {name: "Screen and sleep", desc: I18n.t("Lock, screen off, sleep timers"), source: "SettingsIdle.qml", wmOnly: true},
        {name: "Network", desc: I18n.t("Wi-Fi, saved networks, DNS, advanced"), source: "SettingsNetwork.qml", wmOnly: true},
        {name: "Bluetooth", desc: I18n.t("Pair and connect devices, headphone codecs"), source: "SettingsBluetooth.qml", wmOnly: true},
        {name: "Sound", desc: I18n.t("Output, input, volume"), source: "SettingsSound.qml", wmOnly: true},
        {name: "Notifications", desc: I18n.t("Do not disturb, popup time, history"), source: "SettingsNotifications.qml", wmOnly: true},
        {name: "Default apps", desc: I18n.t("Browser, folders, pictures, videos"), source: "SettingsDefaults.qml", wmOnly: true},
        {name: "Accessibility", desc: I18n.t("Bigger text, high contrast, screen reader"), source: "SettingsAccessibility.qml"},
        {name: "Language and input", desc: I18n.t("System language, input methods"), source: "SettingsLanguage.qml"},
        {name: "Updates", desc: I18n.t("What is waiting, update now"), source: "SettingsUpdates.qml"},
        {name: "Extras", desc: I18n.t("Gaming, browsers, Flatpak, more desktops"), source: "SettingsExtras.qml"},
        {name: "Apps", desc: I18n.t("Search, install, remove"), source: "SettingsApps.qml"},
        {name: "Performance", desc: I18n.t("Power profile, scheduler, services"), source: "SettingsPerformance.qml", advanced: true},
        {name: "Kernel", desc: I18n.t("Default kernel and fallback"), source: "SettingsKernel.qml", advanced: true},
        {name: "Boot", desc: I18n.t("Menu timeout, kernel options"), source: "SettingsBoot.qml", advanced: true},
        {name: "Snapshots", desc: I18n.t("Restore points before updates"), source: "SettingsSnapshots.qml", btrfsOnly: true},
        {name: "Health", desc: I18n.t("Quick check of the system"), source: "SettingsHealth.qml"},
        {name: "Toggles", desc: nateliOnly ? I18n.t("Sudo, battery, game mode") : I18n.t("Night light, desktop widgets, sudo"), source: "SettingsToggles.qml"},
        {name: "About", desc: I18n.t("Version"), source: "SettingsAbout.qml"}
    ]
    Process {
        running: true
        command: ["findmnt", "-no", "FSTYPE", "/"]
        stdout: StdioCollector { onStreamFinished: {
            // Snapshots joins the list now: stay on the page that is open (or was asked for)
            const name = window.selectedIndex >= 0 ? window.pages[window.selectedIndex].name : window.wanted
            window.btrfs = text.trim() === "btrfs"
            const i = window.pages.findIndex(p => p.name === name)
            if (i >= 0) window.selectedIndex = i
        } }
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
                    Text { textFormat: Text.PlainText; Layout.fillWidth: true; text: I18n.t("Settings"); color: Theme.fg; font.family: Theme.font; font.pixelSize: 18; font.bold: true }
                    Text {
                        textFormat: Text.PlainText
                        text: "×"; color: Theme.dim; font.family: Theme.font; font.pixelSize: 20
                        MouseArea { anchors.fill: parent; onClicked: window.close() }
                    }
                }
                Rectangle {
                    Layout.fillWidth: true
                    height: 36
                    radius: 4 * Theme.round
                    color: window.selectedIndex === -1 ? Theme.bg : "transparent"
                    Text { textFormat: Text.PlainText; anchors.left: parent.left; anchors.leftMargin: 10; anchors.verticalCenter: parent.verticalCenter; text: I18n.t("Home"); color: window.selectedIndex === -1 ? Theme.fg : Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                    MouseArea { anchors.fill: parent; onClicked: window.selectedIndex = -1 }
                }
                ListView {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    model: window.pages
                    spacing: 3
                    delegate: Rectangle {
                        required property int index
                        required property var modelData
                        width: ListView.view.width
                        height: 36
                        radius: 4 * Theme.round
                        color: window.selectedIndex === index ? Theme.bg : "transparent"
                        Text { textFormat: Text.PlainText; anchors.left: parent.left; anchors.leftMargin: 10; anchors.verticalCenter: parent.verticalCenter; text: I18n.t(modelData.name); color: window.selectedIndex === index ? Theme.fg : Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                        MouseArea { anchors.fill: parent; onClicked: window.selectedIndex = index }
                        Accessible.role: Accessible.PageTab
                        Accessible.name: I18n.t(modelData.name)
                        Accessible.onPressAction: window.selectedIndex = index
                    }
                }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    SettingsButton { Layout.fillWidth: true; implicitWidth: 0; label: I18n.t("Simple"); selected: ShellState.settingsSimple; onClicked: { window.selectedIndex = -1; ShellState.settingsSimple = true } }
                    SettingsButton { Layout.fillWidth: true; implicitWidth: 0; label: I18n.t("All"); selected: !ShellState.settingsSimple; onClicked: { window.selectedIndex = -1; ShellState.settingsSimple = false } }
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
            // one tile per page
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
                    Text { textFormat: Text.PlainText; text: I18n.t("Nateli Settings"); color: Theme.fg; font.family: Theme.font; font.pixelSize: 24; font.bold: true }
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
                                    Text { textFormat: Text.PlainText; text: I18n.t(modelData.name); color: Theme.fg; font.family: Theme.font; font.pixelSize: 15; font.bold: true }
                                    Text { textFormat: Text.PlainText; Layout.fillWidth: true; text: modelData.desc; color: Theme.dim; elide: Text.ElideRight; font.family: Theme.font; font.pixelSize: Theme.fontSize }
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
