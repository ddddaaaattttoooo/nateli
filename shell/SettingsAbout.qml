import QtQuick
import QtQuick.Layouts
import QtQuick.Effects

SettingsPage {
    title: I18n.t("About")
    // White logo file, drawn in the theme's text color so light themes show it too.
    Item {
        implicitWidth: 96; implicitHeight: 96
        Image { id: logo; anchors.fill: parent; source: "file:///usr/share/nateli/nateli-logo-128.png"; sourceSize.width: 96; sourceSize.height: 96; fillMode: Image.PreserveAspectFit; visible: false }
        MultiEffect { anchors.fill: parent; source: logo; colorization: 1; colorizationColor: Theme.fg }
    }
    Text { text: Theme.productName + I18n.t("  0.2.1 \"Anarekli\""); color: Theme.fg; font.family: Theme.font; font.pixelSize: 18; font.bold: true }
    Text { text: I18n.t("A light, minimal Void Linux desktop."); color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
    Item { Layout.fillHeight: true }   // keeps everything at the top
}
