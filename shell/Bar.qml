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

    // Settings > Look: top, bottom, left or right; solid, floating (inset with round corners) or see-through.
    readonly property string pos: ShellState.barPosition
    readonly property bool vertical: pos === "left" || pos === "right"
    readonly property bool floating: ShellState.barStyle === "floating"
    anchors { top: pos !== "bottom"; bottom: pos !== "top"; left: pos !== "right"; right: pos !== "left" }
    margins {
        top: floating && pos !== "bottom" ? 6 : 0; bottom: floating && pos !== "top" ? 6 : 0
        left: floating && pos !== "right" ? 8 : 0; right: floating && pos !== "left" ? 8 : 0
    }
    implicitHeight: vertical ? 0 : 28
    implicitWidth: vertical ? 40 : 0
    color: "transparent"
    Rectangle {
        anchors.fill: parent
        radius: bar.floating ? 10 : 0
        color: ShellState.barStyle === "clear" ? Qt.rgba(Theme.bg.r, Theme.bg.g, Theme.bg.b, 0.35) : Theme.bg
        border.width: bar.floating ? 1 : 0
        border.color: Theme.border
    }

    SystemClock { id: clock; precision: ShellState.clockSeconds ? SystemClock.Seconds : SystemClock.Minutes }
    // "Stay awake" in the control center: no screen-off/lock while on.
    IdleInhibitor { window: bar; enabled: ShellState.caffeine }

    // Start: logo, workspaces, window title (title only when horizontal).
    GridLayout {
        flow: bar.vertical ? GridLayout.TopToBottom : GridLayout.LeftToRight
        rows: bar.vertical ? -1 : 1
        columns: bar.vertical ? 1 : -1
        anchors.left: bar.vertical ? undefined : parent.left
        anchors.leftMargin: 10
        anchors.verticalCenter: bar.vertical ? undefined : parent.verticalCenter
        anchors.top: bar.vertical ? parent.top : undefined
        anchors.topMargin: 10
        anchors.horizontalCenter: bar.vertical ? parent.horizontalCenter : undefined
        width: bar.vertical ? implicitWidth : parent.width / 3
        rowSpacing: 10; columnSpacing: 12
        // Nateli logo: opens the dashboard.
        Item {
            Layout.alignment: Qt.AlignCenter
            implicitWidth: 16; implicitHeight: 16
            Image { id: logo; anchors.fill: parent; source: "file:///usr/share/nateli/nateli-logo-64.png"; sourceSize.width: 32; sourceSize.height: 32; visible: false }
            MultiEffect { anchors.fill: parent; source: logo; colorization: 1; colorizationColor: ShellState.dashboardOpen ? Theme.accent : Theme.fg }
            MouseArea { anchors { fill: parent; margins: -6 } onClicked: ShellState.toggleDashboard() }
        }
        Workspaces { vertical: bar.vertical; Layout.alignment: Qt.AlignCenter }
        BarText {
            visible: !bar.vertical
            Layout.fillWidth: true
            elide: Text.ElideRight
            text: ToplevelManager.activeToplevel?.title ?? ""
        }
    }

    // Middle: date and time (hours over minutes when vertical).
    BarText {
        anchors.centerIn: parent
        color: Theme.fg
        font.bold: true
        horizontalAlignment: Text.AlignHCenter
        lineHeight: 0.9
        text: bar.vertical
              ? ShellState.hours(clock.date) + "\n" + Qt.formatTime(clock.date, "mm") + (ShellState.clockSeconds ? "\n" + Qt.formatTime(clock.date, "ss") : "")
              : (ShellState.barDate === "none" ? "" : Qt.formatDate(clock.date, ShellState.barDate === "short" ? "d/M" : "ddd d MMM") + "  ")
                + ShellState.time(clock.date, ShellState.clockSeconds)
        MouseArea { anchors { fill: parent; margins: -6 } onClicked: ShellState.toggleDashboard() }
    }

    // End: now playing, tray, status, notifications, control center.
    GridLayout {
        flow: bar.vertical ? GridLayout.TopToBottom : GridLayout.LeftToRight
        rows: bar.vertical ? -1 : 1
        columns: bar.vertical ? 1 : -1
        anchors.right: bar.vertical ? undefined : parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: bar.vertical ? undefined : parent.verticalCenter
        anchors.bottom: bar.vertical ? parent.bottom : undefined
        anchors.bottomMargin: 12
        anchors.horizontalCenter: bar.vertical ? parent.horizontalCenter : undefined
        rowSpacing: 12; columnSpacing: 14
        // Now playing: title while something plays; click = play/pause, opens nothing.
        BarText {
            readonly property var player: Mpris.players.values.find(p => p.isPlaying) ?? null
            visible: player !== null && !bar.vertical
            Layout.maximumWidth: 220
            elide: Text.ElideRight
            text: "󰎆 " + (player?.trackTitle || player?.identity || "")
            MouseArea { anchors.fill: parent; onClicked: parent.player?.togglePlaying() }
        }
        Tray { vertical: bar.vertical; Layout.alignment: Qt.AlignCenter }
        Updates { Layout.alignment: Qt.AlignCenter; horizontalAlignment: Text.AlignHCenter }
        Network { Layout.alignment: Qt.AlignCenter; horizontalAlignment: Text.AlignHCenter }
        Volume { Layout.alignment: Qt.AlignCenter; horizontalAlignment: Text.AlignHCenter }
        Battery { Layout.alignment: Qt.AlignCenter; horizontalAlignment: Text.AlignHCenter }
        BarText {
            Layout.alignment: Qt.AlignCenter
            text: ShellState.dnd ? "󰂛" : "󰂚"
            color: ShellState.history.count > 0 && !ShellState.dashboardOpen ? Theme.accent : Theme.dim
            MouseArea { anchors { fill: parent; margins: -4 } onClicked: ShellState.toggleDashboard() }
        }
        BarText {
            Layout.alignment: Qt.AlignCenter
            text: "󰒓"
            color: ShellState.controlOpen ? Theme.accent : Theme.fg
            MouseArea { anchors { fill: parent; margins: -4 } onClicked: ShellState.toggleControl() }
        }
    }
}
