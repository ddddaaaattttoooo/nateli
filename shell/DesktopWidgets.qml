import QtQuick
import QtQuick.Effects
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
    LazyLoader {
        active: ShellState.widgetClock && root.screen0 !== null
        Layer {
            anchors { top: true; left: true }
            margins { top: 64; left: 56 }
            implicitWidth: clockCol.implicitWidth + 24
            implicitHeight: clockCol.implicitHeight + 24
            SystemClock { id: clock; precision: SystemClock.Minutes }
            ColumnLayout {
                id: clockCol
                anchors.centerIn: parent
                spacing: 0
                layer.enabled: true
                layer.effect: MultiEffect { shadowEnabled: true; shadowColor: "#c0000000"; shadowBlur: 0.6; shadowVerticalOffset: 2 }
                Text {
                    text: Qt.formatDate(clock.date, "dddd").toUpperCase()
                    font.family: Theme.font; font.pixelSize: 13; font.letterSpacing: 6; color: "#b0ffffff"
                }
                Text {
                    text: Qt.formatTime(clock.date, "HH:mm")
                    font.family: Theme.font; font.pixelSize: 88; font.bold: true; color: "#ffffff"
                }
                Text {
                    text: Qt.formatDate(clock.date, "d MMMM yyyy")
                    font.family: Theme.font; font.pixelSize: 15; color: "#d0ffffff"
                }
            }
        }
    }

    // --- music player (only while a player is open) ---
    LazyLoader {
        active: ShellState.widgetMedia && root.screen0 !== null && root.player !== null
        Layer {
            id: media
            anchors { bottom: true; left: true }
            margins { bottom: 56; left: 56 }
            implicitWidth: 380
            implicitHeight: 112
            readonly property var p: root.player
            // MPRIS does not push the position; ask once a second while playing.
            Timer { interval: 1000; repeat: true; running: media.p?.isPlaying ?? false; onTriggered: media.p.positionChanged() }
            Rectangle {
                anchors.fill: parent
                radius: 16
                color: "#8c000000"
                border.width: 1
                border.color: "#26ffffff"
                RowLayout {
                    anchors { fill: parent; margins: 12 }
                    spacing: 14
                    Rectangle {
                        Layout.preferredWidth: 88; Layout.preferredHeight: 88
                        radius: 10; color: "#1affffff"; clip: true
                        Image {
                            anchors.fill: parent
                            source: media.p?.trackArtUrl ?? ""
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            sourceSize.width: 176; sourceSize.height: 176
                        }
                        Text { anchors.centerIn: parent; visible: !(media.p?.trackArtUrl); text: "󰎆"; font.family: Theme.font; font.pixelSize: 30; color: "#80ffffff" }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 3
                        Text { Layout.fillWidth: true; elide: Text.ElideRight; text: media.p?.trackTitle || media.p?.identity || ""; font.family: Theme.font; font.pixelSize: 14; font.bold: true; color: "#ffffff" }
                        Text { Layout.fillWidth: true; elide: Text.ElideRight; text: media.p?.trackArtist ?? ""; font.family: Theme.font; font.pixelSize: 12; color: "#b0ffffff" }
                        Rectangle {
                            Layout.fillWidth: true; Layout.topMargin: 6
                            implicitHeight: 3; radius: 2; color: "#33ffffff"
                            visible: (media.p?.lengthSupported ?? false) && media.p.length > 0
                            Rectangle {
                                height: parent.height; radius: 2; color: "#ffffff"
                                width: parent.width * Math.min(1, (media.p?.position ?? 0) / Math.max(1, media.p?.length ?? 1))
                            }
                        }
                        Item { Layout.fillHeight: true }
                        RowLayout {
                            spacing: 22
                            Repeater {
                                model: [
                                    { icon: "󰒮", act: () => media.p.previous(), ok: media.p?.canGoPrevious ?? false },
                                    { icon: media.p?.isPlaying ? "󰏤" : "󰐊", act: () => media.p.togglePlaying(), ok: media.p?.canTogglePlaying ?? false },
                                    { icon: "󰒭", act: () => media.p.next(), ok: media.p?.canGoNext ?? false }
                                ]
                                Text {
                                    required property var modelData
                                    text: modelData.icon
                                    opacity: modelData.ok ? 1 : 0.3
                                    font.family: Theme.font; font.pixelSize: 20; color: "#ffffff"
                                    MouseArea { anchors { fill: parent; margins: -6 } enabled: parent.modelData.ok; onClicked: parent.modelData.act() }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
