import QtQuick
import QtQuick.Layouts
import Quickshell.Io

// Default kernel: the newest installed, or a fixed series (e.g. the linux6.18 fallback).
SettingsPage {
    id: page
    title: I18n.t("Kernel")
    property var kernels: []   // [{name, isDefault}]
    Process {
        id: list
        command: ["nateli-ctl", "kernel", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = []
                for (const line of text.split("\n")) {
                    const f = line.trim().split(" ")
                    if (f[0]) out.push({ name: f[0], isDefault: f[1] === "default" })
                }
                page.kernels = out
            }
        }
    }
    Component.onCompleted: list.running = true
    onMessageChanged: if (message === "") list.running = true

    Text {
        Layout.fillWidth: true
        wrapMode: Text.WordWrap
        text: I18n.t("Which kernel starts by default. \"newest\" always boots the latest installed kernel; pick linux6.18 to stay on the long-term fallback.")
        color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize
    }
    Repeater {
        model: page.kernels
        RowLayout {
            required property var modelData
            Layout.fillWidth: true
            Text {
                Layout.fillWidth: true
                text: modelData.name + (modelData.isDefault ? I18n.t("  · default") : "")
                color: modelData.isDefault ? Theme.fg : Theme.dim
                font.family: Theme.font; font.pixelSize: Theme.fontSize
            }
            SettingsButton {
                visible: !modelData.isDefault
                label: I18n.t("Make default")
                onClicked: page.run(["nateli-ctl", "kernel", "default", modelData.name])
            }
        }
    }
    Item { Layout.fillHeight: true }   // keeps everything at the top
}
