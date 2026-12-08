import QtQuick
import QtQuick.Layouts

SettingsPage {
    id: page
    title: "Toggles"
    Text { text: "Passwordless sudo"; color: Theme.fg; font.family: Theme.font; font.pixelSize: 15 }
    Text {
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        color: Theme.dim
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
        text: "When enabled, any program you run can act as root without asking. This setting turns off after 30 minutes or when you restart. Only enable it if you understand the risk."
    }
    RowLayout {
        SettingsButton {
            label: page.value("sudo-nopasswd", "off") === "on" ? "Turn off" : "Turn on"
            selected: page.value("sudo-nopasswd", "off") === "on"
            onClicked: {
                if (page.value("sudo-nopasswd", "off") === "on") page.run(["nateli-ctl", "sudo-nopasswd", "off"])
                else page.run(["nateli-sudo-toggle"])
            }
        }
        Text { text: "Current: " + page.value("sudo-nopasswd", "off"); color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
    }
}
