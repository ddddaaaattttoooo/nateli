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
        text: "On the wallpaper, behind your windows. All off until you switch them on. The music player shows only while something plays. Window managers only."
    }
    Flow {
        Layout.fillWidth: true
        spacing: 8
        SettingsButton { label: "Clock"; selected: ShellState.widgetClock; onClicked: ShellState.widgetClock = !ShellState.widgetClock }
        SettingsButton { label: "Music player"; selected: ShellState.widgetMedia; onClicked: ShellState.widgetMedia = !ShellState.widgetMedia }
        SettingsButton { label: "System"; selected: ShellState.widgetSystem; onClicked: ShellState.widgetSystem = !ShellState.widgetSystem }
        SettingsButton { label: "Calendar"; selected: ShellState.widgetCalendar; onClicked: ShellState.widgetCalendar = !ShellState.widgetCalendar }
    }
    RowLayout {
        visible: ShellState.widgetClock
        spacing: 8
        Text { text: "Clock style"; color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
        Repeater {
            model: [{id: "stacked", n: "Stacked"}, {id: "line", n: "One line"}, {id: "small", n: "Small"}]
            SettingsButton {
                required property var modelData
                label: modelData.n
                selected: ShellState.widgetClockStyle === modelData.id
                onClicked: ShellState.widgetClockStyle = modelData.id
            }
        }
    }

    // Battery charge limit (only on laptops whose firmware supports it).
    property string battery: "unsupported"
    property string batteryAuto: ""   // "" = no battery
    Process {
        id: batState
        command: ["nateli-ctl", "battery", "get"]
        stdout: StdioCollector {
            onStreamFinished: {
                const v = {};
                text.trim().split("\n").forEach(l => { const i = l.indexOf("="); if (i > 0) v[l.slice(0, i)] = l.slice(i + 1); });
                page.battery = v.battery || "unsupported";
                page.batteryAuto = v.auto || "";
            }
        }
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

    Text { Layout.topMargin: 16; visible: page.batteryAuto !== ""; text: "Power saver on battery"; color: Theme.fg; font.family: Theme.font; font.pixelSize: 15 }
    Text {
        Layout.fillWidth: true
        visible: page.batteryAuto !== ""
        wrapMode: Text.Wrap
        color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize
        text: "Switch to power saver when you unplug the charger, and back to balanced when you plug it in."
    }
    RowLayout {
        visible: page.batteryAuto !== ""
        SettingsButton { label: "On"; selected: page.batteryAuto === "on"; onClicked: page.run(["nateli-ctl", "battery", "auto", "on"]) }
        SettingsButton { label: "Off"; selected: page.batteryAuto === "off"; onClicked: page.run(["nateli-ctl", "battery", "auto", "off"]) }
    }
    // Game mode (needs the Gaming extra): what nateli-game-mode does while a game runs. ~/.config/nateli/gamemode
    property string gameConf: ""
    Process {
        id: gameState
        running: true
        command: ["sh", "-c", "cat \"${XDG_CONFIG_HOME:-$HOME/.config}/nateli/gamemode\" 2>/dev/null; true"]
        stdout: StdioCollector { onStreamFinished: page.gameConf = text }
    }
    function gameOn(key) { return page.gameConf.indexOf(key + "=0") < 0 }
    Process { id: gameSet; onExited: gameState.running = true }
    function gameToggle(key) {
        const v = gameOn(key) ? "0" : "1"
        gameSet.command = ["sh", "-c", "f=\"${XDG_CONFIG_HOME:-$HOME/.config}/nateli/gamemode\"; mkdir -p \"${f%/*}\"; " +
                           "{ grep -v \"^$1=\" \"$f\" 2>/dev/null; echo \"$1=$2\"; } > \"$f.new\" && mv \"$f.new\" \"$f\"", "sh", key, v]
        gameSet.running = true
    }
    Text { Layout.topMargin: 16; text: "While a game runs"; color: Theme.fg; font.family: Theme.font; font.pixelSize: 15 }
    Text {
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize
        text: "With the Gaming extra, games started from Lutris, or from Steam with \"game-performance %command%\", switch these on and back off when they close."
    }
    RowLayout {
        SettingsButton { label: "Do not disturb"; selected: page.gameOn("DND"); onClicked: page.gameToggle("DND") }
        SettingsButton { label: "Gaming CPU scheduler"; selected: page.gameOn("SCHED"); onClicked: page.gameToggle("SCHED") }
    }
    Item { Layout.fillHeight: true }   // keeps everything at the top
}
