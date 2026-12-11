import QtQuick
import QtQuick.Layouts

// Notifications: Do not disturb, how long popups stay, clear the history in the dashboard.
SettingsPage {
    id: page
    title: "Notifications"

    component Label: Text { Layout.preferredWidth: 130; color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }

    RowLayout {
        spacing: 8
        Label { text: "Do not disturb" }
        SettingsButton { label: "Off"; selected: !ShellState.dnd; onClicked: ShellState.dnd = false }
        SettingsButton { label: "On"; selected: ShellState.dnd; onClicked: ShellState.dnd = true }
    }
    Text {
        Layout.fillWidth: true; wrapMode: Text.Wrap
        text: "While on, only urgent notifications pop up; the rest wait in the dashboard (Super+D)."
        color: Theme.dim; font.family: Theme.font; font.pixelSize: 11
    }
    RowLayout {
        spacing: 8
        Label { text: "Popups stay" }
        Repeater {
            model: [{s: 3, n: "3 s"}, {s: 5, n: "5 s"}, {s: 10, n: "10 s"}, {s: 0, n: "Until closed"}]
            SettingsButton { required property var modelData; label: modelData.n; selected: ShellState.popupSeconds === modelData.s; onClicked: ShellState.popupSeconds = modelData.s }
        }
    }
    RowLayout {
        spacing: 8
        Label { text: "History" }
        SettingsButton { label: "Clear all"; enabled: ShellState.history.count > 0; onClicked: ShellState.history.clear() }
        Text { text: ShellState.history.count + " in the dashboard"; color: Theme.dim; font.family: Theme.font; font.pixelSize: 11 }
    }
    Item { Layout.fillHeight: true }
}
