import QtQuick
import QtQuick.Layouts
import Quickshell.Io

// Default apps: which app opens links, folders, pictures... (nateli-defaults writes ~/.config/mimeapps.list).
SettingsPage {
    id: page
    title: I18n.t("Default apps")
    property var kinds: []
    readonly property var names: ({ browser: I18n.t("Web browser"), files: I18n.t("Folders"), text: I18n.t("Text files"), images: I18n.t("Pictures"),
                                     video: "Videos", music: "Music", pdf: "PDF documents" })
    Process {
        id: list
        running: true
        command: ["nateli-defaults", "list"]
        stdout: StdioCollector {
            onStreamFinished: page.kinds = text.split("\n").filter(l => l.trim()).map(l => JSON.parse(l))
        }
    }
    onMessageChanged: if (message === "") list.running = true

    Text {
        textFormat: Text.PlainText
        Layout.fillWidth: true; wrapMode: Text.Wrap
        text: I18n.t("Which app opens what. Only installed apps that can open each kind are listed.")
        color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize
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
            spacing: 14
            Repeater {
                model: page.kinds
                RowLayout {
                    id: row
                    required property var modelData
                    Layout.fillWidth: true
                    spacing: 8
                    Text { textFormat: Text.PlainText; Layout.preferredWidth: 130; Layout.alignment: Qt.AlignTop; Layout.topMargin: 9; text: page.names[row.modelData.kind] ?? row.modelData.kind; color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                    Flow {
                        Layout.fillWidth: true
                        spacing: 8
                        Text { textFormat: Text.PlainText; visible: row.modelData.apps.length === 0; text: I18n.t("No app installed for this."); color: Theme.dim; font.family: Theme.font; font.pixelSize: 11; height: 34; verticalAlignment: Text.AlignVCenter }
                        Repeater {
                            model: row.modelData.apps
                            SettingsButton {
                                required property var modelData
                                label: modelData.name
                                selected: row.modelData.current === modelData.id
                                onClicked: page.run(["nateli-defaults", "set", row.modelData.kind, modelData.id])
                            }
                        }
                    }
                }
            }
        }
    }
}
