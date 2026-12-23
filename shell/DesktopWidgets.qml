import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Mpris

// Widgets on the wallpaper of the first screen, below all windows, each switched on in
// Settings > Toggles (all off by default): clock (three styles), music player (only while
// something plays), system rings, calendar. Text is always light: the wallpaper is dark in every theme.
// Each one is loaded only while switched on.
Scope {
    id: root
    readonly property var screen0: Quickshell.screens[0] ?? null
    readonly property var player: Mpris.players.values.find(p => p.isPlaying) ?? Mpris.players.values[0] ?? null
    readonly property color glass: "#99000000"
    readonly property color edge: "#1fffffff"

    component Layer: PanelWindow {
        screen: root.screen0
        aboveWindows: false   // under windows, on Wayland and X11
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
    }
    // Dark glass card the system and calendar widgets sit on.
    component Glass: Rectangle {
        anchors.fill: parent
        radius: 18 * Theme.round
        color: root.glass
        border.width: 1; border.color: root.edge
    }

    // --- clock ---
    LazyLoader {
        active: ShellState.widgetClock && root.screen0 !== null
        Layer {
            id: clockWin
            anchors { top: true; left: true }
            margins { top: 64; left: 56 }
            implicitWidth: clockItem.implicitWidth + 24
            implicitHeight: clockItem.implicitHeight + 24
            SystemClock { id: clock; precision: SystemClock.Minutes }
            readonly property string style: ShellState.widgetClockStyle
            readonly property string dateText: I18n.upper(Qt.formatDate(clock.date, "dddd · d MMM"))
            ColumnLayout {
                id: clockItem
                anchors.centerIn: parent
                spacing: clockWin.style === "stacked" ? -18 : 0
                // stacked: hours over minutes, minutes dimmed
                Text { textFormat: Text.PlainText; visible: clockWin.style === "stacked"; text: ShellState.hours(clock.date); font.family: Theme.font; font.pixelSize: 112; font.bold: true; color: "#ffffff" }
                Text { textFormat: Text.PlainText; visible: clockWin.style === "stacked"; text: Qt.formatTime(clock.date, "mm"); font.family: Theme.font; font.pixelSize: 112; font.bold: true; color: "#59ffffff" }
                // line: one big line; small: compact
                Text { textFormat: Text.PlainText; visible: clockWin.style !== "stacked"; text: ShellState.time(clock.date, false); font.family: Theme.font; font.bold: true; color: "#ffffff"
                       font.pixelSize: clockWin.style === "small" ? 44 : 96 }
                Text {
                    textFormat: Text.PlainText
                    Layout.topMargin: clockWin.style === "stacked" ? 22 : 2
                    text: clockWin.dateText
                    font.family: Theme.font; font.pixelSize: clockWin.style === "small" ? 10 : 12; font.letterSpacing: 4; color: "#b0ffffff"
                }
            }
        }
    }

    // --- system rings ---
    LazyLoader {
        active: ShellState.widgetSystem && root.screen0 !== null
        Layer {
            anchors { top: true; right: true }
            margins { top: 64; right: 56 }
            implicitWidth: 300
            implicitHeight: 150
            SysInfo { id: sys }
            Glass {
                RowLayout {
                    anchors { fill: parent; margins: 16 }
                    Ring { label: I18n.t("CPU"); value: sys.cpu; detail: sys.temp >= 0 ? sys.temp + "°C" : " "; fg: "#ffffff"; dim: "#a6ffffff"; track: "#26ffffff"; accent: "#ffffff" }
                    Ring { label: I18n.t("Memory"); value: sys.ram; detail: sys.ramText; fg: "#ffffff"; dim: "#a6ffffff"; track: "#26ffffff"; accent: "#ffffff" }
                    Ring { label: I18n.t("Disk"); value: sys.disk; detail: sys.diskText; fg: "#ffffff"; dim: "#a6ffffff"; track: "#26ffffff"; accent: "#ffffff" }
                }
            }
        }
    }

    // --- calendar ---
    LazyLoader {
        active: ShellState.widgetCalendar && root.screen0 !== null
        Layer {
            anchors { bottom: true; right: true }
            margins { bottom: 56; right: 56 }
            implicitWidth: 260
            implicitHeight: calCol.implicitHeight + 32
            SystemClock { id: day; precision: SystemClock.Hours }
            Glass {
                ColumnLayout {
                    id: calCol
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 16 }
                    spacing: 8
                    Text { textFormat: Text.PlainText; text: Qt.formatDate(day.date, "MMMM yyyy"); font.family: Theme.font; font.pixelSize: 13; font.bold: true; color: "#ffffff" }
                    MonthGrid {
                        Layout.fillWidth: true
                        month: day.date; today: day.date; cell: 26
                        fg: "#ffffff"; dim: "#80ffffff"; faint: "#33ffffff"; accent: "#ffffff"; onAccent: "#000000"
                    }
                }
            }
        }
    }

    // --- music player (only while a player is open) ---
    LazyLoader {
        active: ShellState.widgetMedia && root.screen0 !== null && root.player !== null
        Layer {
            anchors { bottom: true; left: true }
            margins { bottom: 56; left: 56 }
            implicitWidth: 400
            implicitHeight: 150
            MediaCard {
                anchors.fill: parent
                large: true
                fg: "#ffffff"; dim: "#a6ffffff"; surface: root.glass
                border.width: 1; border.color: root.edge
            }
        }
    }
}
