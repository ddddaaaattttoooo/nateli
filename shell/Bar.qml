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
    // Settings > Bar and dock: auto-hide leaves a thin strip that brings the bar back under the pointer.
    readonly property bool shown: !ShellState.barAutohide || hover.hovered || ShellState.dashboardOpen || ShellState.controlOpen
    exclusiveZone: ShellState.barAutohide ? 0 : (vertical ? implicitWidth : implicitHeight)
    HoverHandler { id: hover }

    // Settings > Look: top, bottom, left or right; solid, floating (inset with round corners) or see-through.
    readonly property string pos: ShellState.barPosition
    readonly property bool vertical: pos === "left" || pos === "right"
    readonly property bool floating: ShellState.barStyle === "floating"
    anchors { top: pos !== "bottom"; bottom: pos !== "top"; left: pos !== "right"; right: pos !== "left" }
    margins {
        top: floating && pos !== "bottom" ? 6 : 0; bottom: floating && pos !== "top" ? 6 : 0
        left: floating && pos !== "right" ? 8 : 0; right: floating && pos !== "left" ? 8 : 0
    }
    implicitHeight: vertical ? 0 : (shown ? 28 : 3)
    implicitWidth: vertical ? (shown ? 40 : 3) : 0
    color: "transparent"
    Rectangle {
        anchors.fill: parent
        visible: bar.shown
        radius: bar.floating ? 10 * Theme.round : 0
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
        visible: bar.shown
        // Nateli logo: opens the dashboard.
        Item {
            Layout.alignment: Qt.AlignCenter
            implicitWidth: 16; implicitHeight: 16
            Image { id: logo; anchors.fill: parent; source: "file:///usr/share/nateli/nateli-logo-64.png"; sourceSize.width: 32; sourceSize.height: 32; visible: false }
            MultiEffect { anchors.fill: parent; source: logo; colorization: 1; colorizationColor: ShellState.dashboardOpen ? Theme.accent : Theme.fg }
            MouseArea { anchors { fill: parent; margins: -6 } onClicked: ShellState.toggleDashboard() }
        }
        Workspaces { visible: ShellState.barWorkspaces; vertical: bar.vertical; Layout.alignment: Qt.AlignCenter }
        BarText {
            visible: !bar.vertical && ShellState.barTitle
            Layout.fillWidth: true
            elide: Text.ElideRight
            text: ToplevelManager.activeToplevel?.title ?? ""
        }
    }

    // Middle: date and time (hours over minutes when vertical).
    BarText {
        visible: bar.shown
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

    // End: the items picked in Settings > Bar and dock, in their order.
    GridLayout {
        visible: bar.shown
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
        Repeater {
            model: ShellState.barRight
            Loader {
                required property string modelData
                Layout.alignment: Qt.AlignCenter
                sourceComponent: ({ media: media, tray: tray, updates: updates, network: network, volume: volume, battery: battery,
                                    weather: weather, notifications: notifications, control: control })[modelData] ?? null
            }
        }
    }
    // Now playing: title while something plays; click = play/pause, opens nothing.
    Component {
        id: media
        BarText {
            readonly property var player: Mpris.players.values.find(p => p.isPlaying) ?? null
            visible: player !== null && !bar.vertical
            width: Math.min(implicitWidth, 220)
            elide: Text.ElideRight
            text: "󰎆 " + (player?.trackTitle || player?.identity || "")
            MouseArea { anchors.fill: parent; onClicked: parent.player?.togglePlaying() }
        }
    }
    Component { id: tray; Tray { vertical: bar.vertical } }
    Component { id: updates; Updates { horizontalAlignment: Text.AlignHCenter } }
    Component { id: network; Network { horizontalAlignment: Text.AlignHCenter } }
    Component { id: volume; Volume { horizontalAlignment: Text.AlignHCenter } }
    Component { id: battery; Battery { horizontalAlignment: Text.AlignHCenter } }
    Component { id: weather; Weather { horizontalAlignment: Text.AlignHCenter } }
    Component {
        id: notifications
        BarText {
            text: ShellState.dnd ? "󰂛" : "󰂚"
            color: ShellState.history.count > 0 && !ShellState.dashboardOpen ? Theme.accent : Theme.dim
            MouseArea { anchors { fill: parent; margins: -4 } onClicked: ShellState.toggleDashboard() }
        }
    }
    Component {
        id: control
        BarText {
            text: "󰒓"
            color: ShellState.controlOpen ? Theme.accent : Theme.fg
            MouseArea { anchors { fill: parent; margins: -4 } onClicked: ShellState.toggleControl() }
        }
    }
}
