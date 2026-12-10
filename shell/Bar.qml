import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Mpris

PanelWindow {
    id: bar
    required property var modelData
    screen: modelData
    visible: !ShellState.barHidden

    // Settings > Look: top or bottom; solid, floating (inset with round corners) or clear.
    readonly property bool bottom: ShellState.barPosition === "bottom"
    readonly property bool floating: ShellState.barStyle === "floating"
    anchors { top: !bottom; bottom: bottom; left: true; right: true }
    margins { top: floating && !bottom ? 6 : 0; bottom: floating && bottom ? 6 : 0; left: floating ? 8 : 0; right: floating ? 8 : 0 }
    implicitHeight: 28
    color: "transparent"
    Rectangle {
        anchors.fill: parent
        radius: bar.floating ? 10 : 0
        color: ShellState.barStyle === "clear" ? Qt.rgba(Theme.bg.r, Theme.bg.g, Theme.bg.b, 0.35) : Theme.bg
        border.width: bar.floating ? 1 : 0
        border.color: Theme.border
    }

    SystemClock { id: clock; precision: SystemClock.Minutes }
    // "Stay awake" in the control center: no screen-off/lock while on.
    IdleInhibitor { window: bar; enabled: ShellState.caffeine }

    RowLayout {
        anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter }
        width: parent.width / 3
        spacing: 12
        // Nateli logo: opens the dashboard.
        Item {
            implicitWidth: 16; implicitHeight: 16
            Image { id: logo; anchors.fill: parent; source: "file:///usr/share/nateli/nateli-logo-64.png"; sourceSize.width: 32; sourceSize.height: 32; visible: false }
            MultiEffect { anchors.fill: parent; source: logo; colorization: 1; colorizationColor: ShellState.dashboardOpen ? Theme.accent : Theme.fg }
            MouseArea { anchors { fill: parent; margins: -6 } onClicked: ShellState.toggleDashboard() }
        }
        Workspaces {}
        BarText {
            Layout.fillWidth: true
            elide: Text.ElideRight
            text: ToplevelManager.activeToplevel?.title ?? ""
        }
    }

    BarText {
        anchors.centerIn: parent
        color: Theme.fg
        font.bold: true
        text: Qt.formatDateTime(clock.date, "ddd d MMM  HH:mm")
        MouseArea { anchors { fill: parent; margins: -6 } onClicked: ShellState.toggleDashboard() }
    }

    RowLayout {
        anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
        spacing: 14
        // Now playing: title while something plays; click = play/pause, opens nothing.
        BarText {
            readonly property var player: Mpris.players.values.find(p => p.isPlaying) ?? null
            visible: player !== null
            Layout.maximumWidth: 220
            elide: Text.ElideRight
            text: "󰎆 " + (player?.trackTitle || player?.identity || "")
            MouseArea { anchors.fill: parent; onClicked: parent.player?.togglePlaying() }
        }
        Tray {}
        Updates {}
        Network {}
        Volume {}
        Battery {}
        BarText {
            text: ShellState.dnd ? "󰂛" : "󰂚"
            color: ShellState.history.count > 0 && !ShellState.dashboardOpen ? Theme.accent : Theme.dim
            MouseArea { anchors { fill: parent; margins: -4 } onClicked: ShellState.toggleDashboard() }
        }
        BarText {
            text: "󰒓"
            color: ShellState.controlOpen ? Theme.accent : Theme.fg
            MouseArea { anchors { fill: parent; margins: -4 } onClicked: ShellState.toggleControl() }
        }
    }
}
