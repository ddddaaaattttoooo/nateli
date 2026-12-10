import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets

// Stacks icons when the bar is on the left or right.
GridLayout {
    property bool vertical: false
    columns: vertical ? 1 : -1
    rowSpacing: 6; columnSpacing: 6
    Repeater {
        model: SystemTray.items
        IconImage {
            required property var modelData
            implicitSize: 14
            source: modelData.icon
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: mouse => mouse.button === Qt.RightButton && modelData.hasMenu
                    ? modelData.display(parent.QsWindow.window, mouse.x, mouse.y)
                    : modelData.activate()
            }
        }
    }
}
