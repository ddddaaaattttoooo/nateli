import QtQuick
import QtQuick.Layouts

// Quick-toggle tile: icon, name, state line; filled with the accent colour when on.
Rectangle {
    id: tile
    property string icon
    property string label
    property string detail
    property bool on: false
    property bool arrow: false      // shows a ">" area on the right that opens a list under the tiles
    property bool expanded: false
    signal clicked()
    signal expand()

    Layout.fillWidth: true
    implicitHeight: 54
    radius: 12 * Theme.round
    color: on ? Theme.accent : (hover.containsMouse ? Theme.border : Theme.bgAlt)

    RowLayout {
        anchors { fill: parent; leftMargin: 12; rightMargin: 10 }
        spacing: 10
        Text { textFormat: Text.PlainText; text: tile.icon; font.family: Theme.font; font.pixelSize: 18; color: tile.on ? Theme.bg : Theme.fg }
        ColumnLayout {
            spacing: 0
            Layout.fillWidth: true
            Layout.rightMargin: tile.arrow ? 30 : 0
            Text { textFormat: Text.PlainText; text: tile.label; font.family: Theme.font; font.pixelSize: 12; font.bold: true; color: tile.on ? Theme.bg : Theme.fg; elide: Text.ElideRight; Layout.fillWidth: true }
            Text { textFormat: Text.PlainText; text: tile.detail; visible: text !== ""; font.family: Theme.font; font.pixelSize: 10; color: tile.on ? Theme.bg : Theme.dim; elide: Text.ElideRight; Layout.fillWidth: true }
        }
    }
    MouseArea { id: hover; anchors.fill: parent; hoverEnabled: true; onClicked: tile.clicked() }
    Rectangle {
        visible: tile.arrow
        anchors { right: parent.right; top: parent.top; bottom: parent.bottom; margins: 6 }
        width: 32
        radius: 8 * Theme.round
        color: arrowHover.containsMouse ? Qt.rgba(0, 0, 0, 0.15) : "transparent"
        Text {
            textFormat: Text.PlainText
            anchors.centerIn: parent
            text: "󰅀"
            rotation: tile.expanded ? 180 : 0
            Behavior on rotation { NumberAnimation { duration: 160 } }
            font.family: Theme.font; font.pixelSize: 16; color: tile.on ? Theme.bg : Theme.fg
        }
        MouseArea { id: arrowHover; anchors.fill: parent; hoverEnabled: true; onClicked: tile.expand() }
    }
}
