import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Mpris

// Widgets on the wallpaper of the first screen, below all windows: a big clock and, while
// something plays, the music player. Text is always light: the wallpaper is dark in every theme.
Scope {
    id: root
    readonly property var screen0: Quickshell.screens[0] ?? null
    readonly property var player: Mpris.players.values.find(p => p.isPlaying) ?? Mpris.players.values[0] ?? null

    component Layer: PanelWindow {
        screen: root.screen0
        WlrLayershell.layer: WlrLayer.Bottom
        WlrLayershell.namespace: "nateli-widgets"
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
    }

    // --- clock ---
    Layer {
        visible: ShellState.widgetClock && root.screen0 !== null
        anchors { top: true; left: true }
        margins { top: 64; left: 56 }
        implicitWidth: clockCol.implicitWidth + 24
        implicitHeight: clockCol.implicitHeight + 24
        SystemClock { id: clock; precision: SystemClock.Minutes }
        ColumnLayout {
            id: clockCol
            anchors.centerIn: parent
            spacing: -18
            // Hours over minutes, minutes dimmed.
            Text { text: Qt.formatTime(clock.date, "HH"); font.family: Theme.font; font.pixelSize: 112; font.bold: true; color: "#ffffff" }
            Text { text: Qt.formatTime(clock.date, "mm"); font.family: Theme.font; font.pixelSize: 112; font.bold: true; color: "#59ffffff" }
            Text {
                Layout.topMargin: 22
                text: Qt.formatDate(clock.date, "dddd · d MMM").toUpperCase()
                font.family: Theme.font; font.pixelSize: 12; font.letterSpacing: 4; color: "#b0ffffff"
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
                fg: "#ffffff"; dim: "#a6ffffff"; surface: "#99000000"
                border.width: 1; border.color: "#1fffffff"
            }
        }
    }
}
