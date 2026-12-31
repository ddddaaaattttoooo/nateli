import QtQuick
import QtQuick.Layouts

// Notifications: Do not disturb, how long popups stay, clear the history in the dashboard.
SettingsPage {
    id: page
    title: I18n.t("Notifications")

    component Label: Text { textFormat: Text.PlainText; Layout.preferredWidth: 130; color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }

    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        Label { text: I18n.t("Do not disturb") }
        Flow {
            Layout.fillWidth: true
            spacing: 8
            SettingsButton { label: I18n.t("Off"); selected: !ShellState.dnd; onClicked: ShellState.dnd = false }
            SettingsButton { label: I18n.t("On"); selected: ShellState.dnd; onClicked: ShellState.dnd = true }
        }
    }
    Text {
        textFormat: Text.PlainText
        Layout.fillWidth: true; wrapMode: Text.Wrap
        text: I18n.t("While on, only urgent notifications pop up; the rest wait in the dashboard (Super+D).")
        color: Theme.dim; font.family: Theme.font; font.pixelSize: 11
    }
    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        Label { text: I18n.t("Popups stay") }
        Flow {
            Layout.fillWidth: true
            spacing: 8
            Repeater {
                model: [{s: 3, n: "3 s"}, {s: 5, n: "5 s"}, {s: 10, n: "10 s"}, {s: 0, n: I18n.t("Until closed")}]
                SettingsButton { required property var modelData; label: modelData.n; selected: ShellState.popupSeconds === modelData.s; onClicked: ShellState.popupSeconds = modelData.s }
            }
        }
    }
    RowLayout {
        spacing: 8
        Label { text: I18n.t("History") }
        SettingsButton { label: I18n.t("Clear all"); enabled: ShellState.history.count > 0; onClicked: ShellState.history.clear() }
        Text { textFormat: Text.PlainText; text: ShellState.history.count + I18n.t(" in the dashboard"); color: Theme.dim; font.family: Theme.font; font.pixelSize: 11 }
    }
    Item { Layout.fillHeight: true }
}
