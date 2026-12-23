import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Pipewire

// Sound: pick the output and input device, their volume and mute (PipeWire).
SettingsPage {
    id: page
    title: I18n.t("Sound")
    readonly property var devices: Pipewire.nodes.values.filter(n => n.audio && !n.isStream)
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    PwObjectTracker { objects: [page.sink, page.source] }

    component Section: ColumnLayout {
        id: sec
        property string name
        property bool sinks
        property var current
        property string icon
        property string mutedIcon
        Layout.fillWidth: true
        spacing: 8
        Text { textFormat: Text.PlainText; text: I18n.caps(sec.name); color: Theme.dim; font.family: Theme.font; font.pixelSize: 10; font.bold: true; font.letterSpacing: 2 }
        RowLayout {
            Layout.fillWidth: true
            visible: sec.current !== null
            spacing: 10
            SliderRow {
                Layout.fillWidth: true
                icon: (sec.current?.audio?.muted ?? false) ? sec.mutedIcon : sec.icon
                value: sec.current?.audio?.volume ?? 0
                onMoved: v => { if (sec.current?.audio) { sec.current.audio.muted = false; sec.current.audio.volume = v } }
            }
            SettingsButton {
                label: (sec.current?.audio?.muted ?? false) ? I18n.t("Unmute") : I18n.t("Mute")
                onClicked: if (sec.current?.audio) sec.current.audio.muted = !sec.current.audio.muted
            }
        }
        Text {
            textFormat: Text.PlainText
            visible: page.devices.filter(n => n.isSink === sec.sinks).length === 0
            text: I18n.t("No device found."); color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize
        }
        Repeater {
            model: page.devices.filter(n => n.isSink === sec.sinks)
            Rectangle {
                id: dev
                required property var modelData
                readonly property bool active: sec.current === modelData
                Layout.fillWidth: true
                implicitHeight: 42; radius: 10 * Theme.round
                color: active ? Theme.bgAlt : "transparent"
                border.color: Theme.border; border.width: active ? 0 : 1
                Text {
                    textFormat: Text.PlainText
                    anchors { left: parent.left; leftMargin: 14; right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
                    text: (dev.active ? "● " : "") + (dev.modelData.description || dev.modelData.nickname || dev.modelData.name)
                    color: dev.active ? Theme.fg : Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize; elide: Text.ElideRight
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        if (sec.sinks) Pipewire.preferredDefaultAudioSink = dev.modelData
                        else Pipewire.preferredDefaultAudioSource = dev.modelData
                    }
                }
            }
        }
    }

    Flickable {
        Layout.fillWidth: true
        Layout.fillHeight: true
        contentHeight: col.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        ColumnLayout {
            id: col
            width: parent.width
            spacing: 24
            Section { name: "Output"; sinks: true; current: page.sink; icon: "󰕾"; mutedIcon: "󰝟" }
            Section { name: "Input"; sinks: false; current: page.source; icon: "󰍬"; mutedIcon: "󰍭" }
        }
    }
}
