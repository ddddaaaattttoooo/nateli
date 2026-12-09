import QtQuick
import QtQuick.Layouts
import Quickshell.Io

SettingsPage {
    id: page
    title: "Extras"
    property var extras: ({})
    Process {
        id: list
        command: ["nateli-ctl", "extras", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                const parsed = ({})
                for (const line of text.split("\n")) {
                    const at = line.indexOf("=")
                    if (at > 0) parsed[line.slice(0, at)] = line.slice(at + 1)
                }
                page.extras = parsed
            }
        }
    }
    Component.onCompleted: list.running = true
    ColumnLayout {
        Layout.fillWidth: true
        Repeater {
            model: Object.keys(page.extras)   // every pack nateli-ctl offers, environments included
            RowLayout {
                required property string modelData
                Layout.fillWidth: true
                Text { Layout.fillWidth: true; text: parent.modelData + " · " + (page.extras[parent.modelData] === "installed" ? "Installed" : "Available"); color: Theme.fg; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                SettingsButton {
                    label: page.extras[parent.modelData] === "installed" ? "Remove" : "Install"
                    onClicked: {
                        page.run(["nateli-ctl", "extras", page.extras[parent.modelData] === "installed" ? "remove" : "install", parent.modelData])
                        list.running = true
                    }
                }
            }
        }
    }
}
