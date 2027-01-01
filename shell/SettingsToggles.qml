import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

SettingsPage {
    id: page
    title: I18n.t("Toggles")
    Text { textFormat: Text.PlainText; text: I18n.t("Passwordless sudo"); color: Theme.fg; font.family: Theme.font; font.pixelSize: 15 }
    Text {
        textFormat: Text.PlainText
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        color: Theme.dim
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
        text: I18n.t("When enabled, any program you run can act as root without asking. This setting turns off after 30 minutes or when you restart. Only enable it if you understand the risk.")
    }
    RowLayout {
        SettingsButton {
            label: page.value("sudo-nopasswd", "off") === "on" ? I18n.t("Turn off") : I18n.t("Turn on")
            selected: page.value("sudo-nopasswd", "off") === "on"
            onClicked: {
                if (page.value("sudo-nopasswd", "off") === "on") page.run(["nateli-ctl", "sudo-nopasswd", "off"])
                else page.run(["nateli-sudo-toggle"])
            }
        }
        Text { textFormat: Text.PlainText; text: I18n.t("Current: ") + page.value("sudo-nopasswd", "off"); color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
    }

    // nateli-speaker-tone: on by itself on laptops known to need it, this switch decides for any other.
    property bool toneOn: false
    Process {
        id: toneState
        command: ["nateli-speaker-tone", "status"]
        onExited: exitCode => page.toneOn = exitCode === 0
    }
    Text { textFormat: Text.PlainText; Layout.topMargin: 16; text: I18n.t("Keep speakers awake"); color: Theme.fg; font.family: Theme.font; font.pixelSize: 15 }
    Text {
        textFormat: Text.PlainText
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize
        text: I18n.t("Turn this on if your laptop's speakers cut off the start of sounds. It plays a tone too high and quiet to hear, and uses a little battery.")
    }
    RowLayout {
        SettingsButton {
            label: page.toneOn ? I18n.t("Turn off") : I18n.t("Turn on")
            selected: page.toneOn
            onClicked: page.run(["nateli-speaker-tone", page.toneOn ? "off" : "on"])
        }
    }

    // Night light (wlsunset): on while ~/.config/nateli/nightlight exists; nateli-nightlight toggles it.
    property bool nightOn: false
    Process {
        id: nightState
        command: ["test", "-e", Quickshell.env("HOME") + "/.config/nateli/nightlight"]
        onExited: exitCode => page.nightOn = exitCode === 0
    }
    Component.onCompleted: { nightState.running = true; toneState.running = true; batState.running = true }
    onMessageChanged: if (message === "") { nightState.running = true; toneState.running = true; batState.running = true; gpuState.running = true }

    Text { textFormat: Text.PlainText; Layout.topMargin: 16; visible: !ShellState.desktopApp; text: I18n.t("Night light"); color: Theme.fg; font.family: Theme.font; font.pixelSize: 15 }
    Text {
        textFormat: Text.PlainText
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize
        visible: !ShellState.desktopApp
        text: I18n.t("Warmer colors in the evening, easier on the eyes. Window managers only.")
    }
    RowLayout {
        visible: !ShellState.desktopApp
        SettingsButton {
            label: page.nightOn ? I18n.t("Turn off") : I18n.t("Turn on")
            selected: page.nightOn
            onClicked: page.run(["nateli-nightlight"])
        }
    }

    // Desktop widgets on the wallpaper (DesktopWidgets.qml); saved by ShellState.
    Text { textFormat: Text.PlainText; Layout.topMargin: 16; visible: !ShellState.desktopApp; text: I18n.t("Desktop widgets"); color: Theme.fg; font.family: Theme.font; font.pixelSize: 15 }
    Text {
        textFormat: Text.PlainText
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize
        visible: !ShellState.desktopApp
        text: I18n.t("On the wallpaper, behind your windows. All off until you switch them on. The music player shows only while something plays. Window managers only.")
    }
    Flow {
        Layout.fillWidth: true
        visible: !ShellState.desktopApp
        spacing: 8
        SettingsButton { label: I18n.t("Clock"); selected: ShellState.widgetClock; onClicked: ShellState.widgetClock = !ShellState.widgetClock }
        SettingsButton { label: I18n.t("Music player"); selected: ShellState.widgetMedia; onClicked: ShellState.widgetMedia = !ShellState.widgetMedia }
        SettingsButton { label: I18n.t("System"); selected: ShellState.widgetSystem; onClicked: ShellState.widgetSystem = !ShellState.widgetSystem }
        SettingsButton { label: I18n.t("Calendar"); selected: ShellState.widgetCalendar; onClicked: ShellState.widgetCalendar = !ShellState.widgetCalendar }
    }
    RowLayout {
        Layout.fillWidth: true
        visible: ShellState.widgetClock && !ShellState.desktopApp
        spacing: 8
        Text { textFormat: Text.PlainText; text: I18n.t("Clock style"); color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
        Flow {
            Layout.fillWidth: true
            spacing: 8
            Repeater {
                model: [{id: "stacked", n: I18n.t("Stacked")}, {id: "line", n: I18n.t("One line")}, {id: "small", n: I18n.t("Small")}]
                SettingsButton {
                    required property var modelData
                    label: modelData.n
                    selected: ShellState.widgetClockStyle === modelData.id
                    onClicked: ShellState.widgetClockStyle = modelData.id
                }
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

    Text { textFormat: Text.PlainText; Layout.topMargin: 16; visible: page.battery !== "unsupported"; text: I18n.t("Battery charge limit"); color: Theme.fg; font.family: Theme.font; font.pixelSize: 15 }
    Text {
        textFormat: Text.PlainText
        Layout.fillWidth: true
        visible: page.battery !== "unsupported"
        wrapMode: Text.Wrap
        color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize
        text: I18n.t("Stop charging at 80% to keep the battery healthy longer. Now: ") + page.battery + "%"
    }
    RowLayout {
        visible: page.battery !== "unsupported"
        SettingsButton { label: "80%"; selected: page.battery === "80"; onClicked: page.run(["nateli-ctl", "battery", "limit", "80"]) }
        SettingsButton { label: "100%"; selected: page.battery === "100"; onClicked: page.run(["nateli-ctl", "battery", "limit", "100"]) }
    }

    Text { textFormat: Text.PlainText; Layout.topMargin: 16; visible: page.batteryAuto !== ""; text: I18n.t("Power saver on battery"); color: Theme.fg; font.family: Theme.font; font.pixelSize: 15 }
    Text {
        textFormat: Text.PlainText
        Layout.fillWidth: true
        visible: page.batteryAuto !== ""
        wrapMode: Text.Wrap
        color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize
        text: I18n.t("Switch to power saver when you unplug the charger, and back to balanced when you plug it in.")
    }
    RowLayout {
        visible: page.batteryAuto !== ""
        SettingsButton { label: I18n.t("On"); selected: page.batteryAuto === "on"; onClicked: page.run(["nateli-ctl", "battery", "auto", "on"]) }
        SettingsButton { label: I18n.t("Off"); selected: page.batteryAuto === "off"; onClicked: page.run(["nateli-ctl", "battery", "auto", "off"]) }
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
    Text { textFormat: Text.PlainText; Layout.topMargin: 16; text: I18n.t("While a game runs"); color: Theme.fg; font.family: Theme.font; font.pixelSize: 15 }
    Text {
        textFormat: Text.PlainText
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize
        text: I18n.t("With the Gaming extra, games started from Lutris, or from Steam with \"game-performance %command%\", switch these on and back off when they close.")
    }
    RowLayout {
        SettingsButton { label: I18n.t("Do not disturb"); selected: page.gameOn("DND"); onClicked: page.gameToggle("DND") }
        SettingsButton { label: I18n.t("Gaming CPU scheduler"); selected: page.gameOn("SCHED"); onClicked: page.gameToggle("SCHED") }
    }
    // Steam: game-performance as the launch option of every installed game (nateli-steam-games, Steam closed).
    property var steam: ({})
    Process {
        id: steamState
        running: true
        command: ["nateli-steam-games", "status"]
        stdout: StdioCollector {
            onStreamFinished: {
                const o = {}
                for (const kv of text.trim().split(" ")) { const i = kv.indexOf("="); if (i > 0) o[kv.slice(0, i)] = kv.slice(i + 1) }
                page.steam = o
            }
        }
    }
    property string steamMsg: ""
    Process {
        id: steamSet
        stdout: StdioCollector { id: steamOut }
        stderr: StdioCollector { id: steamErr }
        onExited: code => { page.steamMsg = code === 0 ? steamOut.text.trim() : steamErr.text.trim().replace(/^nateli-steam-games: /, ""); steamState.running = true }
    }
    Text {
        textFormat: Text.PlainText
        Layout.topMargin: 8
        visible: page.steam.steam !== undefined && page.steam.steam !== "missing"
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize
        text: I18n.t("Steam games") + ": " + (page.steam.set ?? 0) + " / " + (page.steam.games ?? 0) + "  ·  " +
              I18n.t("Adds \"game-performance %command%\" to installed games without launch options of their own. Steam has to be closed; press it again after installing new games.")
    }
    RowLayout {
        visible: page.steam.steam !== undefined && page.steam.steam !== "missing"
        SettingsButton { label: I18n.t("Set up all Steam games"); enabled: !steamSet.running; onClicked: { steamSet.command = ["nateli-steam-games", "apply"]; steamSet.running = true } }
        SettingsButton { label: I18n.t("Undo"); visible: Number(page.steam.set ?? 0) > 0; enabled: !steamSet.running; onClicked: { steamSet.command = ["nateli-steam-games", "undo"]; steamSet.running = true } }
    }
    Text {
        textFormat: Text.PlainText
        visible: page.steamMsg !== ""
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        color: Theme.fg; font.family: Theme.font; font.pixelSize: Theme.fontSize
        text: page.steamMsg
    }

    // Games started through game-performance: dedicated graphics on two-chip laptops, FPS counter (MangoHud).
    property bool twoGpus: false
    property bool igpuOnly: false
    property bool fpsOn: false
    property bool hasMango: false
    Process {
        id: gpuState
        running: true
        command: ["sh", "-c", "c=${XDG_CONFIG_HOME:-$HOME/.config}/nateli; " +
            "echo gpus=$(cat /sys/class/drm/card[0-9]*/device/vendor 2>/dev/null | sort -u | grep -c .); " +
            "echo games-gpu=$(cat $c/games-gpu 2>/dev/null); [ -e $c/fps-counter ] && echo fps=on; command -v mangohud >/dev/null && echo mango=yes"]
        stdout: StdioCollector { onStreamFinished: {
            page.twoGpus = /gpus=([2-9])/.test(text)
            page.igpuOnly = text.indexOf("games-gpu=igpu") >= 0
            page.fpsOn = text.indexOf("fps=on") >= 0
            page.hasMango = text.indexOf("mango=yes") >= 0
        } }
    }
    Process { id: gameFile; onExited: gpuState.running = true }
    function setFile(name, content) {
        // content "" removes the file
        gameFile.command = ["sh", "-c", "d=${XDG_CONFIG_HOME:-$HOME/.config}/nateli; mkdir -p \"$d\"; " +
            "if [ -n \"$2\" ]; then printf '%s\\n' \"$2\" > \"$d/$1\"; else rm -f \"$d/$1\"; fi", "sh", name, content]
        gameFile.running = true
    }
    Text {
        textFormat: Text.PlainText
        Layout.topMargin: 8
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize
        text: I18n.t("These apply to games started with \"game-performance %command%\" (Set up all Steam games).")
    }
    RowLayout {
        Layout.fillWidth: true
        visible: page.twoGpus
        Text { textFormat: Text.PlainText; Layout.preferredWidth: 170; text: I18n.t("Graphics for games"); color: Theme.fg; font.family: Theme.font; font.pixelSize: Theme.fontSize }
        Flow {
            Layout.fillWidth: true
            spacing: 8
            SettingsButton { label: I18n.t("Fast (dedicated)"); selected: !page.igpuOnly; onClicked: page.setFile("games-gpu", "") }
            SettingsButton { label: I18n.t("Battery saver (built-in)"); selected: page.igpuOnly; onClicked: page.setFile("games-gpu", "igpu") }
        }
    }
    RowLayout {
        Text { textFormat: Text.PlainText; Layout.preferredWidth: 170; text: I18n.t("FPS counter"); color: Theme.fg; font.family: Theme.font; font.pixelSize: Theme.fontSize }
        SettingsButton { label: I18n.t("Off"); selected: !page.fpsOn; onClicked: page.setFile("fps-counter", "") }
        SettingsButton {
            label: I18n.t("On"); selected: page.fpsOn
            onClicked: {
                page.setFile("fps-counter", "on")
                if (!page.hasMango) page.run(["nateli-ctl", "extras", "install", "fpscounter"])   // MangoHud, asks for the password
            }
        }
    }
    Item { Layout.fillHeight: true }   // keeps everything at the top
}
