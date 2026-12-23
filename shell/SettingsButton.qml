import QtQuick

Rectangle {
    id: root
    property string label: ""
    property bool selected: false
    signal clicked()
    implicitWidth: Math.max(100, text.implicitWidth + 28)
    implicitHeight: 34
    radius: 4 * Theme.round
    color: selected ? Theme.fg : Theme.bgAlt
    // Keyboard: Tab reaches every button, Enter or Space presses it; the focused one gets an accent ring.
    activeFocusOnTab: visible && enabled
    border.color: activeFocus ? Theme.accent : Theme.border
    border.width: activeFocus ? 2 : 1
    Keys.onReturnPressed: root.clicked()
    Keys.onEnterPressed: root.clicked()
    Keys.onSpacePressed: root.clicked()
    Accessible.role: Accessible.Button
    Accessible.name: root.label
    Accessible.onPressAction: root.clicked()
    Text { textFormat: Text.PlainText; id: text; anchors.centerIn: parent; text: root.label; color: root.selected ? Theme.bg : Theme.fg; font.family: Theme.font; font.pixelSize: Theme.fontSize }
    MouseArea { anchors.fill: parent; onClicked: root.clicked() }
}
