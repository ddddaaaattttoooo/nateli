import QtQuick
import QtQuick.Layouts
import Quickshell.Bluetooth

// Bluetooth: on/off, search, pair, connect, forget (BlueZ through Quickshell).
SettingsPage {
    id: page
    title: "Bluetooth"
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var devices: (adapter?.devices.values ?? []).slice()
        .sort((a, b) => (b.connected - a.connected) || (b.paired - a.paired) || (a.name || "").localeCompare(b.name || ""))
    // Stop searching when the page closes: it drains the battery.
    Component.onDestruction: if (adapter) adapter.discovering = false

    Text {
        visible: !page.adapter
        text: "No Bluetooth adapter found."
        color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize
    }
    RowLayout {
        visible: !!page.adapter
        spacing: 10
        SettingsButton {
            label: page.adapter?.enabled ? "Bluetooth is on" : "Bluetooth is off"
            selected: page.adapter?.enabled ?? false
            onClicked: page.adapter.enabled = !page.adapter.enabled
        }
        SettingsButton {
            visible: page.adapter?.enabled ?? false
            label: page.adapter?.discovering ? "Searching… (stop)" : "Search for devices"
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
                text: "No devices yet. Put your device in pairing mode and press Search."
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
                            text: row.d.pairing ? "Pairing…" : row.d.connected ? "Connected" + (row.d.batteryAvailable ? " · battery " + Math.round(row.d.battery * 100) + "%" : "")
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
                            label: "Pair"; selected: true
                            onClicked: { row.d.trusted = true; row.d.pair() }
                        }
                        SettingsButton {
                            visible: row.d.paired
                            label: row.d.connected ? "Disconnect" : "Connect"
                            selected: !row.d.connected
                            onClicked: row.d.connected ? row.d.disconnect() : row.d.connect()
                        }
                        SettingsButton { visible: row.d.paired; label: "Forget"; onClicked: row.d.forget() }
                    }
                }
            }
        }
    }
}
