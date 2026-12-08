import QtQuick
import QtQuick.Layouts
import Quickshell.Io

SettingsPage {
    id: page
    title: "Appearance"
    property var themes: []
    function loadThemes() {
        themeList.running = true
        currentTheme.running = true
    }
    Component.onCompleted: loadThemes()
    Process {
        id: themeList
        command: ["nateli-theme", "list"]
        stdout: StdioCollector { onStreamFinished: page.themes = text.trim().length ? text.trim().split("\n") : [] }
    }
    Process {
        id: currentTheme
        command: ["nateli-theme", "current"]
        stdout: StdioCollector { onStreamFinished: page.status = Object.assign({}, page.status, { "theme": text.trim() }) }
    }
    Text { text: "Theme"; color: Theme.fg; font.family: Theme.font; font.pixelSize: 15 }
    Flow {
        Layout.fillWidth: true
        spacing: 8
        Repeater {
            model: page.themes
            SettingsButton {
                required property string modelData
                label: modelData
                selected: modelData === page.value("theme", "mono")
                onClicked: {
                    themeSet.command = ["nateli-theme", "set", modelData]
                    themeSet.running = true
                }
            }
        }
    }
    Process { id: themeSet; command: []; onRunningChanged: if (!running) page.loadThemes() }
}
