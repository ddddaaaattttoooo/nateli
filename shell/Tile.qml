import QtQuick
import QtQuick.Layouts

// Quick-toggle tile: icon, name, state line; filled with the accent colour when on.
Rectangle {
    id: tile
    property string icon
    property string label
    property string detail
    property bool on: false
    signal clicked()

    Layout.fillWidth: true
    implicitHeight: 54
    radius: 12 * Theme.round
    color: on ? Theme.accent : (hover.containsMouse ? Theme.border : Theme.bgAlt)

    RowLayout {
        anchors { fill: parent; leftMargin: 12; rightMargin: 10 }
        spacing: 10
        Text { text: tile.icon; font.family: Theme.font; font.pixelSize: 18; color: tile.on ? Theme.bg : Theme.fg }
        ColumnLayout {
            spacing: 0
            Layout.fillWidth: true
            Text { text: tile.label; font.family: Theme.font; font.pixelSize: 12; font.bold: true; color: tile.on ? Theme.bg : Theme.fg; elide: Text.ElideRight; Layout.fillWidth: true }
            Text { text: tile.detail; visible: text !== ""; font.family: Theme.font; font.pixelSize: 10; color: tile.on ? Theme.bg : Theme.dim; elide: Text.ElideRight; Layout.fillWidth: true }
        }
    }
    MouseArea { id: hover; anchors.fill: parent; hoverEnabled: true; onClicked: tile.clicked() }
}
