import QtQuick
import QtQuick.Layouts
import Quickshell.Io

// Lock, screen-off and sleep times (window managers). Stored by nateli-idle in ~/.config/nateli/idle.
SettingsPage {
    id: page
    title: I18n.t("Screen and sleep")
    property var times: ({lock: "600", screen: "900", sleep: "0"})

    Process {
        id: read
        running: true
        command: ["nateli-idle", "get"]
        stdout: StdioCollector {
            onStreamFinished: {
                const t = ({})
                for (const line of text.split("\n")) {
                    const at = line.indexOf("=")
                    if (at > 0) t[line.slice(0, at)] = line.slice(at + 1)
                }
                page.times = t
            }
        }
    }
    onMessageChanged: if (message === "") read.running = true

    Text {
        textFormat: Text.PlainText
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        text: I18n.t("After this long without using the mouse or keyboard. Changes apply right away.")
        color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize
    }

    Repeater {
        model: [
            {key: "lock", name: "Lock the screen", choices: [300, 600, 900, 1800, 0]},
            {key: "screen", name: "Turn the screen off", choices: [300, 600, 900, 1800, 3600, 0]},
            {key: "sleep", name: "Sleep", choices: [900, 1800, 3600, 7200, 0]}
        ]
        ColumnLayout {
            id: row
            required property var modelData
            Layout.fillWidth: true
            Layout.topMargin: 12
            spacing: 6
            Text { textFormat: Text.PlainText; text: I18n.t(row.modelData.name); color: Theme.fg; font.family: Theme.font; font.pixelSize: 15 }
            Flow {
                Layout.fillWidth: true
                spacing: 6
                Repeater {
                    model: row.modelData.choices
                    SettingsButton {
                        required property int modelData
                        label: modelData === 0 ? I18n.t("Never") : modelData < 3600 ? modelData / 60 + I18n.t(" min") : modelData / 3600 + " h"
                        selected: String(modelData) === page.times[row.modelData.key]
                        onClicked: page.run(["nateli-idle", "set", row.modelData.key, String(modelData)])
                    }
                }
            }
        }
    }
    // Keeps the rows at the top: the page body stretches to the window height.
    Item { Layout.fillHeight: true }
}
