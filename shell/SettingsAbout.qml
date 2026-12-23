import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell.Io

SettingsPage {
    title: I18n.t("About")
    // White logo file, drawn in the theme's text color so light themes show it too.
    Item {
        implicitWidth: 96; implicitHeight: 96
        Image { id: logo; anchors.fill: parent; source: "file:///usr/share/nateli/nateli-logo-128.png"; sourceSize.width: 96; sourceSize.height: 96; fillMode: Image.PreserveAspectFit; visible: false }
        MultiEffect { anchors.fill: parent; source: logo; colorization: 1; colorizationColor: Theme.fg }
    }
    // Version from /etc/os-release, so it never goes stale after an update.
    FileView { id: osRelease; path: "/etc/os-release"; blockLoading: true; printErrors: false }
    readonly property string version: (osRelease.text().match(/^VERSION_ID=["']?([^"'\n]*)/m) || [])[1] || ""
    readonly property string codename: (osRelease.text().match(/^VERSION_CODENAME=["']?([a-z]*)/m) || [])[1] || ""
    Text { textFormat: Text.PlainText; text: Theme.productName + "  " + version + (codename ? "  \"" + I18n.t(codename.charAt(0).toUpperCase() + codename.slice(1)) + "\"" : ""); color: Theme.fg; font.family: Theme.font; font.pixelSize: 18; font.bold: true }
    Text { textFormat: Text.PlainText; text: I18n.t("A light, minimal Void Linux desktop."); color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
    Text { textFormat: Text.PlainText; text: I18n.t("Made by Dato Datukishvili"); color: Theme.fg; font.family: Theme.font; font.pixelSize: Theme.fontSize }
    Item { Layout.fillHeight: true }   // keeps everything at the top
}
