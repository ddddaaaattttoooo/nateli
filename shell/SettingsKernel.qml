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
    // Kernels from the repo that aren't installed yet (6.6 and newer).
    property var available: []
    Process {
        id: avail
        command: ["nateli-ctl", "kernel", "available"]
        stdout: StdioCollector { onStreamFinished: page.available = text.split("\n").map(l => l.trim()).filter(l => l !== "") }
    }
    Component.onCompleted: { list.running = true; avail.running = true }
    onMessageChanged: if (message === "") { list.running = true; avail.running = true }

    Text {
        textFormat: Text.PlainText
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
                textFormat: Text.PlainText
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
            SettingsButton {
                visible: modelData.name !== "newest" && !modelData.isDefault && page.kernels.length > 2
                label: I18n.t("Remove")
                onClicked: page.run(["nateli-ctl", "kernel", "remove", modelData.name])
            }
        }
    }
    Text {
        textFormat: Text.PlainText
        visible: page.available.length > 0
        Layout.topMargin: 12
        text: I18n.t("More kernels"); color: Theme.fg; font.family: Theme.font; font.pixelSize: 15
    }
    Text {
        textFormat: Text.PlainText
        visible: page.available.length > 0
        Layout.fillWidth: true
        wrapMode: Text.WordWrap
        text: I18n.t("Other kernel versions from the Void repo that work with Nateli. Installing one adds it to the boot menu.")
        color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize
    }
    Repeater {
        model: page.available
        RowLayout {
            required property string modelData
            Layout.fillWidth: true
            Text { textFormat: Text.PlainText; Layout.fillWidth: true; text: modelData; color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
            SettingsButton { label: I18n.t("Install"); onClicked: page.run(["nateli-ctl", "kernel", "install", modelData]) }
        }
    }
    Item { Layout.fillHeight: true }   // keeps everything at the top
}
