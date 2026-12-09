import QtQuick

SettingsPage {
    title: "About"
    Text { text: Theme.productName; color: Theme.fg; font.family: Theme.font; font.pixelSize: 18; font.bold: true }
    Text { text: "A light, minimal Void Linux desktop."; color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
}
