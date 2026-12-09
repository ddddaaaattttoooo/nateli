import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: bar
    required property var modelData
    required property var settingsToggle
    screen: modelData

    anchors { top: true; left: true; right: true }
    implicitHeight: 26
    color: Theme.bg

    SystemClock { id: clock; precision: SystemClock.Minutes }

    BarText {
        anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
        width: parent.width / 3
        elide: Text.ElideRight
        text: ToplevelManager.activeToplevel?.title ?? ""
    }

    BarText {
        anchors.centerIn: parent
        color: Theme.fg
        text: Qt.formatDateTime(clock.date, "ddd d MMM  HH:mm")
    }

    RowLayout {
        anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
        spacing: 14
        Tray {}
        Updates {}
        Network {}
        Volume {}
        Battery {}
        BarText {
            text: "⚙"
            color: Theme.fg
            MouseArea { anchors.fill: parent; onClicked: bar.settingsToggle() }
        }
        BarText {
            text: "⏻"
            color: Theme.fg
            MouseArea { anchors.fill: parent; onClicked: Quickshell.execDetached(["rofi-power-menu"]) }
        }
    }
}
