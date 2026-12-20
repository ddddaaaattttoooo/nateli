import QtQuick
import QtQuick.Layouts
import Quickshell.Bluetooth
import Quickshell.Io

// Bluetooth: on/off, search, pair, connect, forget (BlueZ through Quickshell).
SettingsPage {
    id: page
    title: I18n.t("Bluetooth")
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var devices: (adapter?.devices.values ?? []).slice()
        .sort((a, b) => (b.connected - a.connected) || (b.paired - a.paired) || (a.name || "").localeCompare(b.name || ""))
    // bluetoothd is only linked when an adapter was seen at install, and BlueZ does not D-Bus activate.
    property bool service: true
    property bool wantOn: false
    function checkService() { serviceCheck.running = true }
    Component.onCompleted: checkService()
    onAdapterChanged: if (adapter && wantOn) { adapter.enabled = true; wantOn = false }
    // Stop searching when the page closes: it drains the battery.
    Component.onDestruction: if (adapter) adapter.discovering = false

    Process {
        id: serviceCheck
        command: ["sh", "-c", "[ -e /var/service/bluetoothd ]"]
        onExited: code => page.service = code === 0
    }
    Process {
        id: startService
        command: ["nateli-ctl", "service", "on", "bluetoothd"]
        stderr: StdioCollector { id: startErr }
        onExited: code => {
            if (code === 0) {
                page.message = ""
                page.wantOn = true
                page.checkService()
                if (page.adapter) { page.adapter.enabled = true; page.wantOn = false }
            } else {
                page.wantOn = false
                page.message = startErr.text.trim() || I18n.t("Could not start Bluetooth")
            }
        }
    }

    RowLayout {
        visible: !page.adapter
        spacing: 10
        SettingsButton {
            visible: !page.service
            label: I18n.t("Turn on Bluetooth")
            selected: true
            onClicked: if (!startService.running) {
                page.message = I18n.t("Applying…")
                startService.running = true
            }
        }
        Text {
            visible: page.service
            text: I18n.t("No Bluetooth adapter found.")
            color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize
        }
    }
    RowLayout {
        visible: !!page.adapter
        spacing: 10
        SettingsButton {
            label: page.adapter?.enabled ? I18n.t("Bluetooth is on") : I18n.t("Bluetooth is off")
            selected: page.adapter?.enabled ?? false
            onClicked: page.adapter.enabled = !page.adapter.enabled
        }
        SettingsButton {
            visible: page.adapter?.enabled ?? false
            label: page.adapter?.discovering ? I18n.t("Searching… (stop)") : I18n.t("Search for devices")
            onClicked: page.adapter.discovering = !page.adapter.discovering
        }
    }

    Flickable {
        Layout.fillWidth: true
        Layout.fillHeight: true
        contentHeight: col.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        ColumnLayout {
            id: col
            visible: page.adapter?.enabled ?? false
            width: parent.width
            spacing: 6
            Text {
                visible: page.devices.length === 0
                text: I18n.t("No devices yet. Put your device in pairing mode and press Search.")
                color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize
            }
            Repeater {
                model: page.devices
                Rectangle {
                    id: row
                    required property var modelData
                    readonly property var d: modelData
                    Layout.fillWidth: true
                    implicitHeight: 52; radius: 10 * Theme.round
                    color: d.connected ? Theme.bgAlt : "transparent"
                    border.color: Theme.border; border.width: d.connected ? 0 : 1
                    ColumnLayout {
                        anchors { left: parent.left; leftMargin: 14; right: buttons.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
                        spacing: 2
                        Text { Layout.fillWidth: true; text: row.d.name || row.d.address; color: Theme.fg; font.family: Theme.font; font.pixelSize: Theme.fontSize; font.bold: row.d.connected; elide: Text.ElideRight }
                        Text {
                            text: row.d.pairing ? I18n.t("Pairing…") : row.d.connected ? I18n.t("Connected") + (row.d.batteryAvailable ? I18n.t(" · battery ") + Math.round(row.d.battery * 100) + "%" : "")
                                  : row.d.paired ? "Paired" : "Not paired"
                            color: Theme.dim; font.family: Theme.font; font.pixelSize: 11
                        }
                    }
                    Row {
                        id: buttons
                        anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                        spacing: 6
                        SettingsButton {
                            visible: !row.d.paired
                            label: I18n.t("Pair"); selected: true
                            onClicked: { row.d.trusted = true; row.d.pair() }
                        }
                        SettingsButton {
                            visible: row.d.paired
                            label: row.d.connected ? I18n.t("Disconnect") : I18n.t("Connect")
                            selected: !row.d.connected
                            onClicked: row.d.connected ? row.d.disconnect() : row.d.connect()
                        }
                        SettingsButton { visible: row.d.paired; label: I18n.t("Forget"); onClicked: row.d.forget() }
                    }
                }
            }
        }
    }
}
