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
    property string ssid: ""          // connected Wi-Fi, shown on the tile
    property bool wired: false        // a network cable is connected
    property string expanded: ShellState.controlExpand   // "wifi" / "bt": that list is slid open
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
        stdout: StdioCollector { onStreamFinished: { cc.wifiOn = text.trim() === "enabled"; if (cc.wifiOn) cc.endAirplane(); ssidState.running = true } } }
    Process { id: ssidState; command: ["nmcli", "-t", "-f", "TYPE,STATE,CONNECTION", "device"]
        stdout: StdioCollector { onStreamFinished: {
            let s = "", w = false
            for (const l of text.split("\n")) { const f = l.split(":"); if (f[0] === "wifi" && f[1] === "connected") s = f.slice(2).join(":"); if (f[0] === "ethernet" && f[1] === "connected") w = true }
            cc.ssid = s; cc.wired = w } } }
    property string themeName: ""
    property bool btBeforeAirplane: false
    readonly property bool airplane: !cc.wifiOn && !(cc.bt?.enabled ?? false) && cc.airplaneSet
    property bool airplaneSet: false
    Process { id: themeState; running: true; command: ["sh", "-c", 't=$(nateli-theme current); f=/usr/share/nateli/themes/$t.theme; n=$(grep -m1 "^name=" "$f" 2>/dev/null | cut -d= -f2- | tr -d "\\"\'"); echo "${n:-$t}"']
        stdout: StdioCollector { onStreamFinished: cc.themeName = text.trim() } }
    Process { id: airState; running: true; command: ["test", "-e", Quickshell.env("XDG_RUNTIME_DIR") + "/nateli-airplane"]
        onExited: code => cc.airplaneSet = code === 0 }
    // A radio turned on by hand ends airplane mode.
    readonly property bool btPowered: cc.bt?.enabled ?? false
    onBtPoweredChanged: if (cc.btPowered) cc.endAirplane()
    function endAirplane() { if (cc.airplaneSet) { cc.airplaneSet = false; Quickshell.execDetached(["sh", "-c", 'rm -f "$XDG_RUNTIME_DIR/nateli-airplane"']) } }
    function setAirplane(on) {
        if (on) {
            cc.btBeforeAirplane = cc.bt?.enabled ?? false
            if (cc.bt) cc.bt.enabled = false
            cc.run(["sh", "-c", 'nmcli radio all off; : > "$XDG_RUNTIME_DIR/nateli-airplane"'], wifiState)
            cc.airplaneSet = true
        } else {
            cc.run(["sh", "-c", 'nmcli radio all on; rm -f "$XDG_RUNTIME_DIR/nateli-airplane"'], wifiState)
            if (cc.bt && cc.btBeforeAirplane) cc.bt.enabled = true
            cc.airplaneSet = false
        }
    }
    function toggleList(which) { cc.expanded = cc.expanded === which ? "" : which }
    readonly property var btConnected: (cc.bt?.devices.values ?? []).filter(d => d.connected)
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
        anchors {
            top: ShellState.panelBottom ? undefined : parent.top
            bottom: ShellState.panelBottom ? parent.bottom : undefined
            right: ShellState.panelLeft ? undefined : parent.right
            left: ShellState.panelLeft ? parent.left : undefined
            topMargin: ShellState.edgeTop; bottomMargin: ShellState.edgeBottom
            rightMargin: ShellState.edgeRight; leftMargin: ShellState.edgeLeft
        }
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
                Tile { icon: cc.wired ? "󰈀" : cc.wifiOn ? "󰤨" : "󰤭"; label: cc.wired ? I18n.t("Ethernet") : I18n.t("Wi-Fi"); detail: cc.wired ? I18n.t("Connected") : !cc.wifiOn ? I18n.t("Off") : cc.ssid || I18n.t("Not connected"); on: cc.wired || cc.wifiOn
                       arrow: true; expanded: cc.expanded === "wifi"
                       onExpand: { if (!cc.wifiOn && !cc.wired) cc.run(["nmcli", "radio", "wifi", "on"], wifiState); cc.toggleList("wifi") }
                       // On a cable the tile opens the list: switching Wi-Fi off there would look like nothing happened.
                       onClicked: { if (cc.wired) cc.toggleList("wifi"); else cc.run(["nmcli", "radio", "wifi", cc.wifiOn ? "off" : "on"], wifiState) } }
                Tile { icon: "󰂯"; label: I18n.t("Bluetooth")
                       detail: cc.bt ? (!cc.bt.enabled ? I18n.t("Off") : cc.btConnected.length ? (cc.btConnected[0].name || I18n.t("Connected")) : I18n.t("On")) : cc.btLinked ? I18n.t("No adapter") : I18n.t("Off")
                       on: cc.bt?.enabled ?? false
                       arrow: true; expanded: cc.expanded === "bt"
                       onExpand: {
                           if (cc.bt && !cc.bt.enabled) cc.bt.enabled = true
                           else if (!cc.bt && !cc.btLinked && !btOn.running) { cc.wantBt = true; btOn.running = true }
                           cc.toggleList("bt")
                       }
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
                Tile { icon: "󰀝"; label: I18n.t("Airplane mode"); detail: cc.airplane ? I18n.t("On") : I18n.t("Off"); on: cc.airplane
                       onClicked: cc.setAirplane(!cc.airplane) }
                Tile { icon: "󰏘"; label: I18n.t("Theme"); detail: cc.themeName; on: false
                       arrow: true; expanded: cc.expanded === "theme"
                       onExpand: cc.toggleList("theme")
                       onClicked: cc.toggleList("theme") }
            }

            // Wi-Fi / Bluetooth list, slides down under the tiles when an arrow is pressed.
            Item {
                id: drawer
                Layout.fillWidth: true
                clip: true
                implicitHeight: cc.expanded ? Math.min(listLoader.implicitHeight + 42, 360) : 0
                visible: implicitHeight > 0
                Behavior on implicitHeight { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                Rectangle {
                    anchors.fill: parent
                    radius: 12 * Theme.round
                    color: "transparent"; border.color: Theme.border
                    Flickable {
                        anchors { fill: parent; margins: 8; bottomMargin: 34 }
                        contentHeight: listLoader.implicitHeight
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        Loader {
                            id: listLoader
                            width: parent.width
                            active: cc.expanded !== ""
                            sourceComponent: cc.expanded === "bt" ? btList : cc.expanded === "theme" ? themeList : wifiList
                        }
                    }
                    Text {
                        textFormat: Text.PlainText
                        visible: cc.expanded !== "theme"
                        anchors { left: parent.left; bottom: parent.bottom; leftMargin: 14; bottomMargin: 9 }
                        text: cc.expanded === "bt" ? I18n.t("Bluetooth settings") + "  󰅂" : I18n.t("Network settings") + "  󰅂"
                        color: Theme.dim; font.family: Theme.font; font.pixelSize: 11
                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                ShellState.settingsPage = cc.expanded === "bt" ? "Bluetooth" : "Network"
                                ShellState.closeAll()
                                ShellState.openSettings()
                            }
                        }
                    }
                }
                Component { id: wifiList; WifiList { onChanged: wifiState.running = true } }
                Component { id: btList; BtList {} }
                Component { id: themeList; ThemePicker { showTitle: false; onCurrentChanged: themeState.running = true } }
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
                        Text { textFormat: Text.PlainText; anchors.centerIn: parent; text: modelData.icon; font.family: Theme.font; font.pixelSize: 18; color: Theme.fg }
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
