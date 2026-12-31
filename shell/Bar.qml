import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Mpris

PanelWindow {
    id: bar
    required property var modelData
    screen: modelData.screen
    visible: !ShellState.barHidden
    // Settings > Bar and dock: auto-hide leaves a thin strip that brings the bar back under the pointer.
    readonly property bool shown: !ShellState.barAutohide || hover.hovered || ShellState.dashboardOpen || ShellState.controlOpen
    exclusiveZone: ShellState.barAutohide ? 0 : (vertical ? implicitWidth : implicitHeight)
    HoverHandler { id: hover }

    // Settings > Look: top, bottom, left or right; solid, floating (inset with round corners) or see-through.
    readonly property string pos: ShellState.barPosition
    readonly property bool vertical: pos === "left" || pos === "right"
    // Islands: no bar behind, each group (start, clock, end) on its own floating piece.
    readonly property bool islands: ShellState.barStyle === "islands"
    readonly property bool floating: ShellState.barStyle === "floating" || islands
    readonly property int m: ShellState.barMargin
    // OLED care. What burns in is light that stays in one place, so: black behind the items (those pixels are off),
    // no filled shapes or lines, everything one gray until the pointer comes, a new place every minute (45 of them,
    // up to 8 pixels along the bar and 4 across), and all black after a minute without mouse or keyboard.
    readonly property bool oled: ShellState.barOled
    readonly property color base: oled && (Theme.bg.hslLightness < 0.4 || away) ? "#000000" : Theme.bg
    readonly property bool away: oled && (idleL.item?.isIdle ?? false) && !hover.hovered
    Loader { id: idleL; active: bar.oled && !!Quickshell.env("WAYLAND_DISPLAY"); sourceComponent: Component { IdleMonitor { timeout: 60; respectInhibitors: false } } }
    property int driftAt: 22   // the middle
    Timer { interval: 60000; repeat: true; running: bar.oled; onTriggered: bar.driftAt = (bar.driftAt + 1) % 45 }
    readonly property int driftRow: Math.floor(driftAt / 9)
    readonly property int along: oled ? (driftRow % 2 ? 8 - driftAt % 9 : driftAt % 9) * 2 - 8 : 0
    readonly property int across: oled ? Math.round((driftRow - 2) * Math.min(1, (ShellState.barSize - 20) / 2) / 2) : 0
    property real driftX: vertical ? across : along
    property real driftY: vertical ? along : across
    readonly property real inward: (vertical ? driftY : driftX) + (oled ? 8 : 0)   // both ends, by the same amount and never past the edge
    Behavior on driftX { NumberAnimation { duration: 800; easing.type: Easing.InOutQuad } }
    Behavior on driftY { NumberAnimation { duration: 800; easing.type: Easing.InOutQuad } }
    property real ink: away ? 0 : oled && !hover.hovered && !ShellState.dashboardOpen && !ShellState.controlOpen ? 0.53 : 1   // the items, not the black behind
    Behavior on ink { NumberAnimation { duration: 250 } }
    readonly property bool backed: oled && !floating   // the full bar's back stays put, only what is on it moves
    readonly property color fill: Qt.rgba(base.r, base.g, base.b, oled ? 1 : ShellState.barStyle === "clear" ? 0.35 : ShellState.barOpacity)
    anchors { top: pos !== "bottom"; bottom: pos !== "top"; left: pos !== "right"; right: pos !== "left" }
    margins {
        top: floating && pos !== "bottom" ? m : 0; bottom: floating && pos !== "top" ? m : 0
        left: floating && pos !== "right" ? m + 2 : 0; right: floating && pos !== "left" ? m + 2 : 0
    }
    implicitHeight: vertical ? 0 : (shown ? ShellState.barSize : 3)
    implicitWidth: vertical ? (shown ? ShellState.barSize + 12 : 3) : 0
    color: backed && shown ? fill : "transparent"
    component Island: Rectangle {
        required property Item target
        // OLED care: the piece slides along with what is on it, so that stays in its middle.
        readonly property real slide: target === startGroup ? bar.inward : target === endGroup ? -bar.inward : bar.vertical ? bar.driftY : bar.driftX
        transform: Translate { x: bar.vertical ? 0 : slide; y: bar.vertical ? slide : 0 }
        visible: bar.islands && bar.shown && target.visible && target.width > 0
        x: target.x - (bar.vertical ? (stage.width - target.width) / 2 - 2 : 10)
        y: bar.vertical ? target.y - 8 : 0
        width: bar.vertical ? stage.width - 4 : target.width + 20
        height: bar.vertical ? target.height + 16 : stage.height
        radius: 10 * Theme.round
        color: bar.fill
        border.width: !bar.oled && ShellState.barBorder ? 1 : 0
        border.color: Theme.border
    }
    SystemClock { id: clock; precision: ShellState.clockSeconds ? SystemClock.Seconds : SystemClock.Minutes }
    // "Stay awake" in the control center: no screen-off/lock while on.
    IdleInhibitor { window: bar; enabled: ShellState.caffeine }

    // Bar items by name (Settings > Bar and dock puts each on the left, center or right).
    function item(name) {
        return ({ media: media, tray: tray, updates: updates, network: network, volume: volume, battery: battery,
                  weather: weather, notifications: notifications, control: control,
                  cpu: cpu, ram: ram, temp: temp, disk: disk, power: power })[name] ?? null
    }
    // Pills: a rounded piece behind each item, drawn under it so the layout stays the same.
    readonly property int gap: ShellState.barSpacing + (ShellState.barPills ? 8 : 0)
    component Pill: Rectangle {
        visible: ShellState.barPills && !bar.oled && bar.shown && parent.visible && parent.width > 0
        z: -1
        anchors { fill: parent; leftMargin: bar.vertical ? -4 : -7; rightMargin: bar.vertical ? -4 : -7; topMargin: bar.vertical ? -5 : -3; bottomMargin: bar.vertical ? -5 : -3 }
        radius: Math.min(height / 2, 8 * Theme.round + 2)
        color: Theme.bgAlt
    }
    component BarItem: Loader {
        required property string modelData
        Layout.alignment: Qt.AlignCenter
        sourceComponent: bar.item(modelData)
        visible: item?.shown ?? true   // a hidden item leaves no hole
        Pill { visible: ShellState.barPills && !bar.oled && bar.shown && parent.item !== null && parent.item.visible && parent.width > 0 }
    }
    // CPU, memory, temperature and disk: read only while one of them is on the bar
    readonly property var used: ShellState.barLeft.concat(ShellState.barCenter, ShellState.barRight)
    Loader { id: sysL; active: ["cpu", "ram", "temp", "disk"].some(k => bar.used.includes(k)); sourceComponent: Component { SysInfo {} } }
    readonly property var sys: sysL.item

    // Everything drawn.
    Item {
        id: stage
        anchors.fill: parent
        Rectangle {
            anchors.fill: parent
            visible: bar.shown && !bar.islands && !bar.backed
            radius: bar.floating ? 10 * Theme.round : 0
            color: bar.fill
            border.width: !bar.oled && bar.floating && ShellState.barBorder ? 1 : 0
            border.color: Theme.border
        }
        Island { target: startGroup }
        Island { target: centerGroup }
        Island { target: endGroup }

        // Start: logo, workspaces, window title (title only when horizontal), then the items put on the left.
        GridLayout {
            id: startGroup
            opacity: bar.ink; transform: Translate { x: bar.vertical ? bar.driftX : bar.inward; y: bar.vertical ? bar.inward : bar.driftY }
            flow: bar.vertical ? GridLayout.TopToBottom : GridLayout.LeftToRight
            rows: bar.vertical ? -1 : 1
            columns: bar.vertical ? 1 : -1
            anchors.left: bar.vertical ? undefined : parent.left
            anchors.leftMargin: 10
            anchors.verticalCenter: bar.vertical ? undefined : parent.verticalCenter
            anchors.top: bar.vertical ? parent.top : undefined
            anchors.topMargin: 10
            anchors.horizontalCenter: bar.vertical ? parent.horizontalCenter : undefined
            width: bar.vertical ? implicitWidth : bar.islands ? Math.min(implicitWidth, parent.width / 3) : parent.width / 3
            rowSpacing: bar.gap - 4; columnSpacing: bar.gap - 2
            visible: bar.shown
            // Nateli logo: opens the app launcher (rofi).
            Item {
                visible: ShellState.barLogo
                Layout.alignment: Qt.AlignCenter
                implicitWidth: 16; implicitHeight: 16
                Image { id: logo; anchors.fill: parent; source: "file:///usr/share/nateli/nateli-logo-64.png"; sourceSize.width: 32; sourceSize.height: 32; visible: false }
                MultiEffect { anchors.fill: parent; source: logo; colorization: 1; colorizationColor: Theme.fg }
                MouseArea { anchors { fill: parent; margins: -6 } onClicked: Quickshell.execDetached(["rofi", "-show", "drun"]) }
            }
            Workspaces { visible: ShellState.barWorkspaces; vertical: bar.vertical; Layout.alignment: Qt.AlignCenter }
            BarText {
                visible: !bar.vertical && ShellState.barTitle
                Layout.fillWidth: !bar.islands
                Layout.maximumWidth: bar.islands ? 320 : -1
                elide: Text.ElideRight
                text: ToplevelManager.activeToplevel?.title ?? ""
            }
            Repeater { model: ShellState.barLeft; BarItem {} }
        }

        // Middle: date and time (hours over minutes when vertical), with the items put in the center.
        GridLayout {
            id: centerGroup
            opacity: bar.ink; transform: Translate { x: bar.driftX; y: bar.driftY }
            visible: bar.shown
            // In the middle; a long end group pushes it aside instead of drawing over it.
            x: Math.round(bar.vertical ? (parent.width - width) / 2 : Math.min((parent.width - width) / 2, endGroup.x - width - 24))
            y: Math.round(bar.vertical ? Math.min((parent.height - height) / 2, endGroup.y - height - 20) : (parent.height - height) / 2)
            flow: bar.vertical ? GridLayout.TopToBottom : GridLayout.LeftToRight
            rows: bar.vertical ? -1 : 1
            columns: bar.vertical ? 1 : -1
            rowSpacing: bar.gap - 2; columnSpacing: bar.gap
            BarText {
                id: clockText
                Layout.alignment: Qt.AlignCenter
                color: Theme.fg
                font.bold: true
                horizontalAlignment: Text.AlignHCenter
                lineHeight: 0.9
                text: bar.vertical
                      ? ShellState.hours(clock.date) + "\n" + Qt.formatTime(clock.date, "mm") + (ShellState.clockSeconds ? "\n" + Qt.formatTime(clock.date, "ss") : "")
                      : (ShellState.barDate === "none" ? "" : Qt.formatDate(clock.date, ShellState.barDate === "short" ? "d/M" : "ddd d MMM") + "  ")
                        + ShellState.time(clock.date, ShellState.clockSeconds)
                MouseArea { anchors { fill: parent; margins: -6 } onClicked: ShellState.toggleDashboard() }
                Pill {}
            }
            Repeater { model: ShellState.barCenter; BarItem {} }
        }

        // End: the items picked in Settings > Bar and dock, in their order.
        GridLayout {
            id: endGroup
            opacity: bar.ink; transform: Translate { x: bar.vertical ? bar.driftX : -bar.inward; y: bar.vertical ? -bar.inward : bar.driftY }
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
            rowSpacing: bar.gap - 2; columnSpacing: bar.gap
            Repeater { model: ShellState.barRight; BarItem {} }
        }
    }
    // Now playing: title while something plays; click = play/pause, opens nothing.
    Component {
        id: media
        BarText {
            readonly property var player: Mpris.players.values.find(p => p.isPlaying) ?? null
            readonly property bool shown: player !== null && !bar.vertical
            visible: shown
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
            readonly property int count: ShellState.history.count
            text: ShellState.dnd ? "󰂛" : count > 0 ? "󱅫" : "󰂚"   // a dot on the bell: something is waiting
            color: count > 0 && !ShellState.dashboardOpen ? Theme.accent : Theme.fg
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
    Component { id: cpu; BarText { horizontalAlignment: Text.AlignHCenter; text: "󰍛" + ShellState.barSep + Math.round((bar.sys?.cpu ?? 0) * 100) + "%" } }
    Component { id: ram; BarText { horizontalAlignment: Text.AlignHCenter; text: "󰘚" + ShellState.barSep + Math.round((bar.sys?.ram ?? 0) * 100) + "%" } }
    Component { id: temp; BarText { readonly property bool shown: (bar.sys?.temp ?? -1) >= 0; visible: shown; horizontalAlignment: Text.AlignHCenter; text: "󰔏" + ShellState.barSep + (bar.sys?.temp ?? 0) + "°" } }
    Component { id: disk; BarText { horizontalAlignment: Text.AlignHCenter; text: "󰋊" + ShellState.barSep + Math.round((bar.sys?.disk ?? 0) * 100) + "%" } }
    Component {
        id: power
        BarText {
            text: "󰐥"
            color: Theme.fg
            MouseArea { anchors { fill: parent; margins: -4 } onClicked: ShellState.toggleControl() }
        }
    }
}
