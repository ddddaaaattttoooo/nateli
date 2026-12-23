import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell.Services.Mpris

// Now playing (first MPRIS player that is playing, else the first one): blurred cover behind,
// art, title, progress, controls. Hidden when nothing plays media.
// Used by the dashboard (large), the control center and the desktop widget (own colors).
Rectangle {
    id: card
    property bool large: false
    property color fg: Theme.fg
    property color dim: Theme.dim
    property color surface: Theme.bgAlt
    readonly property var players: Mpris.players.values
    readonly property var player: players.find(p => p.isPlaying) ?? players[0] ?? null
    readonly property string art: player?.trackArtUrl ?? ""
    readonly property bool hasLength: (player?.lengthSupported ?? false) && player.length > 0

    visible: player !== null
    Layout.fillWidth: true
    implicitHeight: large ? 150 : 84
    radius: large ? 18 : 14
    color: surface
    clip: true

    function time(s) { s = Math.max(0, Math.floor(s)); return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0") }

    // MPRIS does not push the position; ask once a second while playing and shown.
    Timer { interval: 1000; repeat: true; running: card.visible && (card.player?.isPlaying ?? false); onTriggered: card.player.positionChanged() }

    // Blurred cover as the background, darkened so text stays readable.
    Image {
        id: bgArt
        anchors.fill: parent
        source: card.art
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        sourceSize.width: 64; sourceSize.height: 64
        visible: false
    }
    MultiEffect { anchors.fill: parent; source: bgArt; visible: card.art !== ""; blurEnabled: true; blur: 1; blurMax: 48; opacity: 0.35 }

    RowLayout {
        anchors { fill: parent; margins: card.large ? 14 : 10 }
        spacing: 14
        Rectangle {
            Layout.preferredWidth: card.implicitHeight - (card.large ? 28 : 20)
            Layout.preferredHeight: Layout.preferredWidth
            radius: card.large ? 12 : 9
            color: Qt.rgba(card.fg.r, card.fg.g, card.fg.b, 0.08)
            clip: true
            Image {
                anchors.fill: parent
                source: card.art
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                sourceSize.width: 256; sourceSize.height: 256
            }
            Text { textFormat: Text.PlainText; anchors.centerIn: parent; visible: card.art === ""; text: "󰎆"; font.family: Theme.font; font.pixelSize: card.large ? 34 : 22; color: card.dim }
        }
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 2
            Text { textFormat: Text.PlainText; Layout.fillWidth: true; elide: Text.ElideRight; text: card.player?.trackTitle || card.player?.identity || ""; font.family: Theme.font; font.pixelSize: card.large ? 15 : 12; font.bold: true; color: card.fg }
            Text { textFormat: Text.PlainText; Layout.fillWidth: true; elide: Text.ElideRight; text: card.player?.trackArtist ?? ""; font.family: Theme.font; font.pixelSize: 11; color: card.dim }
            Item { Layout.fillHeight: true }
            // Progress, with times on the large card.
            Rectangle {
                visible: card.hasLength
                Layout.fillWidth: true
                implicitHeight: 3; radius: 2 * Theme.round
                color: Qt.rgba(card.fg.r, card.fg.g, card.fg.b, 0.18)
                Rectangle {
                    height: parent.height; radius: 2 * Theme.round; color: card.fg
                    width: parent.width * Math.min(1, (card.player?.position ?? 0) / Math.max(1, card.player?.length ?? 1))
                }
            }
            RowLayout {
                visible: card.large && card.hasLength
                Layout.fillWidth: true
                Text { textFormat: Text.PlainText; text: card.time(card.player?.position ?? 0); font.family: Theme.font; font.pixelSize: 9; color: card.dim; Layout.fillWidth: true }
                Text { textFormat: Text.PlainText; text: card.time(card.player?.length ?? 0); font.family: Theme.font; font.pixelSize: 9; color: card.dim }
            }
            RowLayout {
                Layout.topMargin: card.large ? 2 : 4
                spacing: card.large ? 16 : 12
                Text {
                    textFormat: Text.PlainText
                    text: "󰒮"; font.family: Theme.font; font.pixelSize: card.large ? 18 : 15; color: card.fg
                    opacity: card.player?.canGoPrevious ? 1 : 0.3
                    MouseArea { anchors { fill: parent; margins: -6 } enabled: card.player?.canGoPrevious ?? false; onClicked: card.player.previous() }
                }
                // Play/pause: filled circle.
                Rectangle {
                    implicitWidth: card.large ? 34 : 26; implicitHeight: implicitWidth; radius: width / 2
                    color: card.fg
                    opacity: card.player?.canTogglePlaying ? 1 : 0.3
                    Text { textFormat: Text.PlainText; anchors.centerIn: parent; text: card.player?.isPlaying ? "󰏤" : "󰐊"; font.family: Theme.font; font.pixelSize: card.large ? 16 : 13; color: card.surface.a < 0.9 ? "#000000" : card.surface }
                    MouseArea { anchors.fill: parent; enabled: card.player?.canTogglePlaying ?? false; onClicked: card.player.togglePlaying() }
                }
                Text {
                    textFormat: Text.PlainText
                    text: "󰒭"; font.family: Theme.font; font.pixelSize: card.large ? 18 : 15; color: card.fg
                    opacity: card.player?.canGoNext ? 1 : 0.3
                    MouseArea { anchors { fill: parent; margins: -6 } enabled: card.player?.canGoNext ?? false; onClicked: card.player.next() }
                }
            }
        }
    }
}
