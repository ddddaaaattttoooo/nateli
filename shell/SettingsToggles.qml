import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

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

    // Night light (wlsunset): on while ~/.config/nateli/nightlight exists; nateli-nightlight toggles it.
    property bool nightOn: false
    Process {
        id: nightState
        command: ["test", "-e", Quickshell.env("HOME") + "/.config/nateli/nightlight"]
        onExited: exitCode => page.nightOn = exitCode === 0
    }
    Component.onCompleted: { nightState.running = true; batState.running = true }
    onMessageChanged: if (message === "") { nightState.running = true; batState.running = true }

    Text { Layout.topMargin: 16; text: "Night light"; color: Theme.fg; font.family: Theme.font; font.pixelSize: 15 }
    Text {
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize
        text: "Warmer colors in the evening, easier on the eyes. Window managers only."
    }
    RowLayout {
        SettingsButton {
            label: page.nightOn ? "Turn off" : "Turn on"
            selected: page.nightOn
            onClicked: page.run(["nateli-nightlight"])
        }
    }

    // Desktop widgets on the wallpaper (DesktopWidgets.qml); saved by ShellState.
    Text { Layout.topMargin: 16; text: "Desktop widgets"; color: Theme.fg; font.family: Theme.font; font.pixelSize: 15 }
    Text {
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize
        text: "On the wallpaper, behind your windows. The music player shows only while something plays. Window managers only."
    }
    RowLayout {
        SettingsButton { label: "Clock"; selected: ShellState.widgetClock; onClicked: ShellState.widgetClock = !ShellState.widgetClock }
        SettingsButton { label: "Music player"; selected: ShellState.widgetMedia; onClicked: ShellState.widgetMedia = !ShellState.widgetMedia }
    }

    // Battery charge limit (only on laptops whose firmware supports it).
    property string battery: "unsupported"
    Process {
        id: batState
        command: ["nateli-ctl", "battery", "get"]
        stdout: StdioCollector { onStreamFinished: page.battery = text.trim().replace("battery=", "") }
    }

    Text { Layout.topMargin: 16; visible: page.battery !== "unsupported"; text: "Battery charge limit"; color: Theme.fg; font.family: Theme.font; font.pixelSize: 15 }
    Text {
        Layout.fillWidth: true
        visible: page.battery !== "unsupported"
        wrapMode: Text.Wrap
        color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize
        text: "Stop charging at 80% to keep the battery healthy longer. Now: " + page.battery + "%"
    }
    RowLayout {
        visible: page.battery !== "unsupported"
        SettingsButton { label: "80%"; selected: page.battery === "80"; onClicked: page.run(["nateli-ctl", "battery", "limit", "80"]) }
        SettingsButton { label: "100%"; selected: page.battery === "100"; onClicked: page.run(["nateli-ctl", "battery", "limit", "100"]) }
    }
}
