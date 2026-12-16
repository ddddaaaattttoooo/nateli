import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower

// Control center (top right): quick toggles, volume + brightness, media, themes, power.
Overlay {
    id: cc
    onDismissed: ShellState.controlOpen = false

    property bool wifiOn: false
    property bool nightOn: false
    property bool btLinked: false     // /var/service/bluetoothd is linked (BlueZ does not D-Bus activate)
    property bool wantBt: false       // the user asked for Bluetooth: power it on when the adapter shows up
    property real brightness: -1          // -1 = no backlight (desktop PC): row hidden
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var bt: Bluetooth.defaultAdapter

    PwObjectTracker { objects: [cc.sink] }

    Component.onCompleted: btCheck.running = true
    onBtChanged: if (cc.bt && cc.wantBt) { cc.bt.enabled = true; cc.wantBt = false }

    Process { id: btCheck; command: ["sh", "-c", "[ -e /var/service/bluetoothd ]"]
        onExited: code => cc.btLinked = code === 0 }
    Process {
        id: btOn
        command: ["nateli-ctl", "service", "on", "bluetoothd"]
        onExited: code => {
            if (code !== 0) { cc.wantBt = false; return }
            btCheck.running = true
            if (cc.bt) { cc.bt.enabled = true; cc.wantBt = false }
        }
    }

    Process { id: wifiState; running: true; command: ["nmcli", "radio", "wifi"]
        stdout: StdioCollector { onStreamFinished: cc.wifiOn = text.trim() === "enabled" } }
    Process { id: nightState; running: true; command: ["test", "-e", Quickshell.env("HOME") + "/.config/nateli/nightlight"]
        onExited: code => cc.nightOn = code === 0 }
    Process { id: lightState; running: true; command: ["sh", "-c", "echo $(brightnessctl -c backlight get) $(brightnessctl -c backlight max)"]
        stdout: StdioCollector { onStreamFinished: { const p = text.trim().split(" "); if (p.length === 2 && +p[1] > 0) cc.brightness = p[0] / p[1] } } }

    function run(cmd, after) {
        const p = Qt.createQmlObject('import Quickshell.Io; Process {}', cc)
        p.command = cmd
        p.exited.connect(() => { if (after) after.running = true; p.destroy() })
        p.running = true
    }
    function profileName(p) {
        return p === PowerProfile.Performance ? "Performance" : p === PowerProfile.PowerSaver ? "Power saver" : "Balanced"
    }

    Card {
        anchors { top: parent.top; right: parent.right; topMargin: ShellState.edgeTop; rightMargin: ShellState.edgeRight }
        width: 380
        height: col.implicitHeight + 32

        ColumnLayout {
            id: col
            anchors { fill: parent; margins: 16 }
            spacing: 14

            GridLayout {
                Layout.fillWidth: true
                columns: 2
                columnSpacing: 8; rowSpacing: 8
                Tile { icon: cc.wifiOn ? "󰤨" : "󰤭"; label: I18n.t("Wi-Fi"); detail: cc.wifiOn ? I18n.t("On") : I18n.t("Off"); on: cc.wifiOn
                       onClicked: cc.run(["nmcli", "radio", "wifi", cc.wifiOn ? "off" : "on"], wifiState) }
                Tile { icon: "󰂯"; label: I18n.t("Bluetooth"); detail: cc.bt ? (cc.bt.enabled ? I18n.t("On") : I18n.t("Off")) : cc.btLinked ? I18n.t("No adapter") : I18n.t("Off"); on: cc.bt?.enabled ?? false
                       onClicked: {
                           if (cc.bt) cc.bt.enabled = !cc.bt.enabled
                           else if (!cc.btLinked && !btOn.running) { cc.wantBt = true; btOn.running = true }
                       } }
                Tile { icon: "󰖔"; label: I18n.t("Night light"); detail: cc.nightOn ? I18n.t("On") : I18n.t("Off"); on: cc.nightOn
                       onClicked: cc.run(["nateli-nightlight"], nightState) }
                Tile { icon: ShellState.dnd ? "󰂛" : "󰂚"; label: I18n.t("Do not disturb"); detail: ShellState.dnd ? I18n.t("Silenced") : I18n.t("Off"); on: ShellState.dnd
                       onClicked: ShellState.dnd = !ShellState.dnd }
                Tile { icon: "󰓅"; label: I18n.t("Power"); detail: cc.profileName(PowerProfiles.profile); on: PowerProfiles.profile === PowerProfile.Performance
                       onClicked: PowerProfiles.profile = PowerProfiles.profile === PowerProfile.Balanced
                                  ? (PowerProfiles.hasPerformanceProfile ? PowerProfile.Performance : PowerProfile.PowerSaver)
                                  : PowerProfiles.profile === PowerProfile.Performance ? PowerProfile.PowerSaver : PowerProfile.Balanced }
                Tile { icon: "󰅶"; label: I18n.t("Stay awake"); detail: ShellState.caffeine ? I18n.t("Screen stays on") : I18n.t("Off"); on: ShellState.caffeine
                       onClicked: ShellState.caffeine = !ShellState.caffeine }
            }

            SliderRow {
                Layout.fillWidth: true
                icon: (cc.sink?.audio?.muted ?? false) ? "󰝟" : "󰕾"
                value: cc.sink?.audio?.volume ?? 0
                onMoved: v => { if (cc.sink?.audio) { cc.sink.audio.muted = false; cc.sink.audio.volume = v } }
            }
            SliderRow {
                Layout.fillWidth: true
                visible: cc.brightness >= 0
                icon: "󰃟"
                value: Math.max(0, cc.brightness)
                onMoved: v => { cc.brightness = Math.max(0.01, v); cc.run(["brightnessctl", "-c", "backlight", "set", Math.round(Math.max(1, v * 100)) + "%"]) }
            }

            MediaCard {}

            ThemePicker { Layout.fillWidth: true }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Repeater {
                    model: [
                        { icon: "󰒓", tip: I18n.t("Settings"), cmd: [] },
                        { icon: "󰌾", tip: I18n.t("Lock"), cmd: ["nateli-lock"] },
                        { icon: "󰤄", tip: I18n.t("Sleep"), cmd: ["loginctl", "suspend"] },
                        { icon: "󰜉", tip: I18n.t("Restart"), cmd: ["loginctl", "reboot"] },
                        { icon: "󰐥", tip: I18n.t("Shut down"), cmd: ["loginctl", "poweroff"] }
                    ]
                    Rectangle {
                        required property var modelData
                        Layout.fillWidth: true
                        implicitHeight: 40
                        radius: 10 * Theme.round
                        color: btn.containsMouse ? Theme.border : Theme.bgAlt
                        Text { anchors.centerIn: parent; text: modelData.icon; font.family: Theme.font; font.pixelSize: 18; color: Theme.fg }
                        MouseArea {
                            id: btn
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: {
                                ShellState.closeAll()
                                if (parent.modelData.cmd.length) Quickshell.execDetached(parent.modelData.cmd)
                                else ShellState.openSettings()
                            }
                        }
                    }
                }
            }
        }
    }
}
