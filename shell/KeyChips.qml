import QtQuick

// Shortcut as key chips: [Super] + [Shift] + [Q]
Row {
    property string combo
    spacing: 4
    Repeater {
        model: parent.combo ? parent.combo.split("+") : []
        Row {
            required property string modelData
            required property int index
            spacing: 4
            Text { textFormat: Text.PlainText; visible: index > 0; text: "+"; color: Theme.dim; font.family: Theme.font; font.pixelSize: 10; anchors.verticalCenter: parent.verticalCenter }
            Rectangle {
                width: Math.max(24, chipText.implicitWidth + 14); height: 24; radius: 6 * Theme.round
                color: Theme.bg; border.color: Theme.border
                Rectangle { anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 1 } height: 2; radius: 1 * Theme.round; color: Theme.border }
                Text { textFormat: Text.PlainText; id: chipText; anchors.centerIn: parent; anchors.verticalCenterOffset: -1; text: KeyNames.chipName(modelData); color: Theme.fg; font.family: Theme.font; font.pixelSize: 10; font.bold: true }
            }
        }
    }
}
