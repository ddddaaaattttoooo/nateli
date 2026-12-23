import QtQuick
import QtQuick.Layouts
import Quickshell.Bluetooth

// Compact Bluetooth list for the control center: paired devices first, tap to connect or pair.
ColumnLayout {
    id: list
    spacing: 4
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var devices: (adapter?.devices.values ?? []).filter(d => d.paired || d.name)
        .sort((a, b) => (b.connected - a.connected) || (b.paired - a.paired) || (a.name || "").localeCompare(b.name || ""))
        .slice(0, 12)
    // Searching drains the battery: only while the list is open.
    onVisibleChanged: if (adapter && adapter.enabled) adapter.discovering = visible
    Component.onCompleted: if (adapter && adapter.enabled && visible) adapter.discovering = true
    Component.onDestruction: if (adapter) adapter.discovering = false

    Text {
        textFormat: Text.PlainText
        visible: list.devices.length === 0
        text: list.adapter?.enabled ? I18n.t("Searching… put your device in pairing mode") : I18n.t("Bluetooth is off")
        color: Theme.dim; font.family: Theme.font; font.pixelSize: 11
    }
    Repeater {
        model: list.devices
        Rectangle {
            id: row
            required property var modelData
            readonly property var d: modelData
            Layout.fillWidth: true
            implicitHeight: 38
            radius: 8 * Theme.round
            color: d.connected || hover.containsMouse ? Theme.bgAlt : "transparent"
            // Pairing alone leaves headphones unconnected: connect right after.
            Connections { target: row.d; function onPairedChanged() { if (row.d.paired && !row.d.connected) row.d.connect() } }
            MouseArea {
                id: hover
                anchors.fill: parent
                hoverEnabled: true
                onClicked: {
                    if (!row.d.paired) { row.d.trusted = true; row.d.pair() }
                    else if (row.d.connected) row.d.disconnect()
                    else row.d.connect()
                }
            }
            RowLayout {
                anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                spacing: 8
                Text {
                    textFormat: Text.PlainText
                    text: /audio|head|ear|speaker/i.test(row.d.icon || "") ? "󰋋" : /mouse/i.test(row.d.icon || "") ? "󰍽"
                          : /keyboard/i.test(row.d.icon || "") ? "󰌌" : /phone/i.test(row.d.icon || "") ? "󰏲"
                          : /game|joystick/i.test(row.d.icon || "") ? "󰊴" : "󰂯"
                    color: Theme.fg; font.family: Theme.font; font.pixelSize: 14
                }
                Text {
                    textFormat: Text.PlainText
                    Layout.fillWidth: true
                    text: row.d.name || row.d.address
                    color: Theme.fg; font.family: Theme.font; font.pixelSize: 12; font.bold: row.d.connected
                    elide: Text.ElideRight
                }
                Text {
                    textFormat: Text.PlainText
                    text: row.d.pairing ? I18n.t("Pairing…")
                          : row.d.state === BluetoothDeviceState.Connecting ? I18n.t("Connecting…")
                          : row.d.connected ? (row.d.batteryAvailable ? Math.round(row.d.battery * 100) + "%" : I18n.t("Connected"))
                          : row.d.paired ? I18n.t("Paired") : I18n.t("Pair")
                    color: Theme.dim; font.family: Theme.font; font.pixelSize: 11
                }
            }
        }
    }
}
