import QtQuick
import QtQuick.Layouts
import Quickshell

Window {
    id: window
    width: 1000
    height: 680
    minimumWidth: 780
    minimumHeight: 520
    visible: true
    color: Theme.bg
    title: "Nateli Settings"

    property int selectedIndex: 0
    readonly property var pages: [
        {name: "Appearance", source: "SettingsAppearance.qml"},
        {name: "Displays", source: "SettingsComingSoon.qml"},
        {name: "Language and input", source: "SettingsLanguage.qml"},
        {name: "Keybinds", source: "SettingsComingSoon.qml"},
        {name: "Performance", source: "SettingsPerformance.qml"},
        {name: "Boot", source: "SettingsComingSoon.qml"},
        {name: "Snapshots", source: "SettingsComingSoon.qml"},
        {name: "Health", source: "SettingsComingSoon.qml"},
        {name: "Extras", source: "SettingsExtras.qml"},
        {name: "Toggles", source: "SettingsToggles.qml"},
        {name: "Kernel", source: "SettingsComingSoon.qml"},
        {name: "About", source: "SettingsAbout.qml"}
    ]

    RowLayout {
        anchors.fill: parent
        spacing: 0
        Rectangle {
            Layout.preferredWidth: 230
            Layout.fillHeight: true
            color: Theme.bgAlt
            border.color: Theme.border
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 14
                spacing: 10
                RowLayout {
                    Layout.fillWidth: true
                    Text { Layout.fillWidth: true; text: "Settings"; color: Theme.fg; font.family: Theme.font; font.pixelSize: 18; font.bold: true }
                    Text {
                        text: "×"; color: Theme.dim; font.family: Theme.font; font.pixelSize: 20
                        MouseArea { anchors.fill: parent; onClicked: window.close() }
                    }
                }
                ListView {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    model: window.pages
                    spacing: 3
                    delegate: Rectangle {
                        required property int index
                        required property var modelData
                        width: ListView.view.width
                        height: 36
                        radius: 4
                        color: window.selectedIndex === index ? Theme.bg : "transparent"
                        Text { anchors.left: parent.left; anchors.leftMargin: 10; anchors.verticalCenter: parent.verticalCenter; text: modelData.name; color: window.selectedIndex === index ? Theme.fg : Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                        MouseArea { anchors.fill: parent; onClicked: window.selectedIndex = index }
                    }
                }
            }
        }
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Loader {
                id: pageLoader
                anchors.fill: parent
                anchors.margins: 28
                source: window.pages[window.selectedIndex].source
                onLoaded: if (item && item.pageTitle !== undefined) item.pageTitle = window.pages[window.selectedIndex].name
            }
        }
    }
}
