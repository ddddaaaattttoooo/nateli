import QtQuick

SettingsPage {
    title: "About"
    Image { source: "file:///usr/share/nateli/nateli-logo-128.png"; sourceSize.width: 96; sourceSize.height: 96; fillMode: Image.PreserveAspectFit }
    Text { text: Theme.productName + "  0.1 \"Entrance\""; color: Theme.fg; font.family: Theme.font; font.pixelSize: 18; font.bold: true }
    Text { text: "A light, minimal Void Linux desktop."; color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
}
