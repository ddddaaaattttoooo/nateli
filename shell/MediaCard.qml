import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris

// Now playing (first MPRIS player that is playing, else the first one): art, title, controls.
// Hidden when nothing plays media.
Rectangle {
    id: card
    property bool large: false
    readonly property var players: Mpris.players.values
    readonly property var player: players.find(p => p.isPlaying) ?? players[0] ?? null

    visible: player !== null
    Layout.fillWidth: true
    implicitHeight: large ? 130 : 76
    radius: 12
    color: Theme.bgAlt

    RowLayout {
        anchors { fill: parent; margins: 10 }
        spacing: 12
        Rectangle {
            Layout.preferredWidth: card.implicitHeight - 20
            Layout.preferredHeight: card.implicitHeight - 20
            radius: 8
            color: Theme.border
            clip: true
            Image {
                anchors.fill: parent
                source: card.player?.trackArtUrl ?? ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                sourceSize.width: 256; sourceSize.height: 256
            }
            Text { anchors.centerIn: parent; visible: !(card.player?.trackArtUrl); text: "󰎆"; font.family: Theme.font; font.pixelSize: 22; color: Theme.dim }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            Text { Layout.fillWidth: true; elide: Text.ElideRight; text: card.player?.trackTitle || card.player?.identity || ""; font.family: Theme.font; font.pixelSize: card.large ? 15 : 12; font.bold: true; color: Theme.fg }
            Text { Layout.fillWidth: true; elide: Text.ElideRight; text: card.player?.trackArtist ?? ""; font.family: Theme.font; font.pixelSize: 11; color: Theme.dim }
            Item { Layout.fillHeight: true }
            RowLayout {
                spacing: 18
                Repeater {
                    model: [
                        { icon: "󰒮", act: () => card.player.previous(), ok: card.player?.canGoPrevious ?? false },
                        { icon: card.player?.isPlaying ? "󰏤" : "󰐊", act: () => card.player.togglePlaying(), ok: card.player?.canTogglePlaying ?? false },
                        { icon: "󰒭", act: () => card.player.next(), ok: card.player?.canGoNext ?? false }
                    ]
                    Text {
                        required property var modelData
                        text: modelData.icon
                        opacity: modelData.ok ? 1 : 0.3
                        font.family: Theme.font; font.pixelSize: card.large ? 22 : 18; color: Theme.fg
                        MouseArea { anchors.fill: parent; enabled: parent.modelData.ok; onClicked: parent.modelData.act() }
                    }
                }
            }
        }
    }
}
