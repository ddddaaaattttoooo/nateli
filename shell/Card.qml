import QtQuick

// Rounded panel surface; swallows clicks so the overlay behind doesn't close.
Rectangle {
    color: Theme.bg
    border.color: Theme.border
    border.width: 1
    radius: 14 * Theme.round
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
}
