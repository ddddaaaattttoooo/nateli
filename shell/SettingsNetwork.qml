import QtQuick
import QtQuick.Layouts
import Quickshell.Io

// Network: Wi-Fi on/off, nearby networks, connect with a password, disconnect, forget (NetworkManager / nmcli).
SettingsPage {
    id: page
    title: I18n.t("Network")
    property bool wifiOn: false
    property bool hasWifi: false    // a wifi device exists (firmware loaded, not blocked)
    property bool checked: false    // the first nmcli answers have arrived
    property var networks: []       // [{ssid, signal, secure, inUse, known}]
    property var known: []          // saved Wi-Fi connection names
    property string asking: ""      // network whose password box is open
    property string wired: ""       // wired connection name, "" when none
    property string editing: ""     // connection whose Advanced box is open
    property bool editingWifi: true
    property bool hidden: false     // "Hidden network" box open

    // nmcli -t escapes ":" inside values as "\:".
    function fields(line) {
        const out = [""]
        for (let i = 0; i < line.length; i++) {
            if (line[i] === "\\" && i + 1 < line.length) out[out.length - 1] += line[++i]
            else if (line[i] === ":") out.push("")
            else out[out.length - 1] += line[i]
        }
        return out
    }
    function rescan() { radio.running = true; scan.running = true; saved.running = true; dev.running = true }
    Component.onCompleted: rescan()
    onMessageChanged: if (message === "") rescan()

    Process {
        id: radio
        command: ["nmcli", "radio", "wifi"]
        stdout: StdioCollector { onStreamFinished: page.wifiOn = text.trim() === "enabled" }
    }
    Process {
        id: scan
        command: ["nmcli", "-t", "-f", "IN-USE,SSID,SIGNAL,SECURITY", "device", "wifi", "list", "--rescan", "auto"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (page.asking !== "") return   // a new list would empty the password box while someone types
                const best = ({})
                for (const line of text.split("\n")) {
                    const f = page.fields(line)
                    if (f.length < 4 || !f[1]) continue
                    const n = { ssid: f[1], signal: parseInt(f[2]) || 0, secure: f[3] !== "" && f[3] !== "--", inUse: f[0] === "*" }
                    if (!best[n.ssid] || n.inUse || n.signal > best[n.ssid].signal) best[n.ssid] = n
                }
                page.networks = Object.values(best).sort((a, b) => (b.inUse - a.inUse) || (b.signal - a.signal))
                page.checked = true
            }
        }
    }
    Process {
        id: saved
        command: ["nmcli", "-t", "-f", "NAME,TYPE", "connection", "show"]
        stdout: StdioCollector {
            onStreamFinished: page.known = text.split("\n").map(l => page.fields(l)).filter(f => f[1] === "802-11-wireless").map(f => f[0])
        }
    }
    Process {
        id: dev
        command: ["nmcli", "-t", "-f", "DEVICE,TYPE,STATE,CONNECTION", "device"]
        stdout: StdioCollector {
            onStreamFinished: {
                let wifi = false
                let wired = ""
                for (const line of text.split("\n")) {
                    const f = page.fields(line)
                    if (f[1] === "wifi") wifi = true
                    if (f[1] === "ethernet" && f[2] === "connected") wired = f[3]
                }
                page.hasWifi = wifi
                page.wired = wired
            }
        }
    }
    // The adapter can appear after login (firmware loads, rfkill unblocked): look again while it's missing.
    Timer {
        interval: 5000
        repeat: true
        running: page.checked && !page.hasWifi
        onTriggered: page.rescan()
    }
    // The password is passed on stdin, never as an argument (arguments are visible to every user in ps).
    Process {
        id: join
        property string ssid
        property string pass
        stdinEnabled: true
        command: ["nateli-wifi-join", ssid]
        stderr: StdioCollector { id: joinErr }
        stdout: StdioCollector { id: joinOut }
        onStarted: { write(pass + "\n"); pass = "" }
        onExited: code => {
            page.message = code === 0 ? "" : (joinErr.text.trim() || joinOut.text.trim() || I18n.t("Could not connect"))
            page.rescan()
        }
    }
    function connect(ssid, pass) {
        if (join.running) return
        asking = ""
        message = I18n.t("Connecting to ") + ssid + "…"
        join.ssid = ssid; join.pass = pass; join.running = true
    }

    RowLayout {
        visible: page.wired !== ""
        spacing: 10
        Text {
            textFormat: Text.PlainText
            text: "󰈀  " + I18n.t("Ethernet") + ": " + I18n.t("Connected")
            color: Theme.fg; font.family: Theme.font; font.pixelSize: Theme.fontSize
        }
        SettingsButton { label: I18n.t("Advanced"); onClicked: { page.editingWifi = false; page.editing = page.editing === page.wired ? "" : page.wired } }
    }
    RowLayout {
        spacing: 10
        SettingsButton {
            label: page.wifiOn ? I18n.t("Wi-Fi is on") : I18n.t("Wi-Fi is off")
            selected: page.wifiOn
            onClicked: page.run(["nmcli", "radio", "wifi", page.wifiOn ? "off" : "on"])
        }
        SettingsButton { visible: page.wifiOn; label: I18n.t("Scan again"); onClicked: page.rescan() }
        SettingsButton { visible: page.wifiOn; label: I18n.t("Hidden network"); onClicked: page.hidden = !page.hidden }
    }

    // Join a network that does not show its name. Password goes on stdin.
    Process {
        id: joinHidden
        property string ssid
        property string pass
        stdinEnabled: true
        command: ["nateli-wifi-join", "--hidden", ssid]
        stderr: StdioCollector { id: hiddenErr }
        onStarted: { write(pass + "\n"); pass = "" }
        onExited: code => { page.message = code === 0 ? "" : (hiddenErr.text.trim() || I18n.t("Could not connect")); page.rescan() }
    }
    RowLayout {
        visible: page.hidden && page.wifiOn
        Layout.fillWidth: true
        spacing: 8
        Rectangle {
            Layout.fillWidth: true; implicitHeight: 34; radius: 6 * Theme.round
            color: Theme.bg; border.color: Theme.border
            TextInput {
                id: hidName
                anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                verticalAlignment: TextInput.AlignVCenter
                color: Theme.fg; font.family: Theme.font; font.pixelSize: Theme.fontSize
                Text { textFormat: Text.PlainText; visible: !hidName.text; anchors.verticalCenter: parent.verticalCenter; text: I18n.t("Network name"); color: Theme.dim; font: hidName.font }
            }
        }
        Rectangle {
            Layout.fillWidth: true; implicitHeight: 34; radius: 6 * Theme.round
            color: Theme.bg; border.color: Theme.border
            TextInput {
                id: hidPass
                anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                verticalAlignment: TextInput.AlignVCenter
                echoMode: TextInput.Password
                color: Theme.fg; font.family: Theme.font; font.pixelSize: Theme.fontSize
                Text { textFormat: Text.PlainText; visible: !hidPass.text; anchors.verticalCenter: parent.verticalCenter; text: I18n.t("Password (empty if open)"); color: Theme.dim; font: hidPass.font }
            }
        }
        SettingsButton {
            label: I18n.t("Join"); selected: true
            onClicked: if (hidName.text && !joinHidden.running) {
                page.message = I18n.t("Connecting to ") + hidName.text + "…"
                joinHidden.ssid = hidName.text; joinHidden.pass = hidPass.text; hidPass.text = ""
                page.hidden = false; joinHidden.running = true
            }
        }
    }

    NetAdvanced {
        visible: page.editing !== ""
        conn: page.editing
        wifi: page.editingWifi
        onDone: error => { page.message = error; if (!error) page.editing = "" }
    }

    Text {
        textFormat: Text.PlainText
        visible: page.checked && !page.hasWifi
        text: I18n.t("No Wi-Fi adapter found.")
        color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize
    }

    Flickable {
        Layout.fillWidth: true
        Layout.fillHeight: true
        contentHeight: col.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        ColumnLayout {
            id: col
            visible: page.wifiOn
            width: parent.width
            spacing: 6
            Text {
                textFormat: Text.PlainText
                visible: page.checked && page.networks.length === 0
                text: I18n.t("No networks found yet.")
                color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize
            }
            Repeater {
                model: page.networks
                Rectangle {
                    id: row
                    required property var modelData
                    readonly property var n: modelData
                    readonly property bool isKnown: page.known.includes(n.ssid)
                    readonly property bool open: page.asking === n.ssid
                    Layout.fillWidth: true
                    implicitHeight: open ? 96 : 48; radius: 10 * Theme.round
                    color: n.inUse ? Theme.bgAlt : "transparent"
                    border.color: Theme.border; border.width: n.inUse ? 0 : 1
                    RowLayout {
                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 8; leftMargin: 14 }
                        height: 32
                        spacing: 8
                        Text {
                            textFormat: Text.PlainText
                            text: row.n.signal > 75 ? "󰤨" : row.n.signal > 50 ? "󰤥" : row.n.signal > 25 ? "󰤢" : "󰤟"
                            color: Theme.fg; font.family: Theme.font; font.pixelSize: 15
                        }
                        Text {
                            textFormat: Text.PlainText
                            Layout.fillWidth: true
                            text: row.n.ssid + (row.n.secure ? "  󰌾" : "") + (row.n.inUse ? I18n.t("  · connected") : row.isKnown ? I18n.t("  · saved") : "")
                            color: row.n.inUse ? Theme.fg : Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize; elide: Text.ElideRight
                        }
                        SettingsButton {
                            visible: !row.n.inUse
                            label: I18n.t("Connect"); selected: true
                            onClicked: row.n.secure && !row.isKnown ? (page.asking = row.n.ssid) : page.connect(row.n.ssid, "")
                        }
                        SettingsButton {
                            visible: row.n.inUse
                            label: I18n.t("Disconnect")
                            onClicked: page.run(["nmcli", "connection", "down", "id", row.n.ssid])
                        }
                        SettingsButton {
                            visible: row.isKnown
                            label: I18n.t("Advanced")
                            onClicked: { page.editingWifi = true; page.editing = page.editing === row.n.ssid ? "" : row.n.ssid }
                        }
                        SettingsButton {
                            visible: row.isKnown
                            label: I18n.t("Forget")
                            onClicked: page.run(["nmcli", "connection", "delete", "id", row.n.ssid])
                        }
                    }
                    RowLayout {
                        visible: row.open
                        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 8; leftMargin: 14 }
                        height: 34
                        spacing: 8
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 34; radius: 6 * Theme.round
                            color: Theme.bg; border.color: Theme.border
                            TextInput {
                                id: pw
                                anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                                verticalAlignment: TextInput.AlignVCenter
                                echoMode: TextInput.Password
                                color: Theme.fg; font.family: Theme.font; font.pixelSize: Theme.fontSize
                                focus: row.open
                                onVisibleChanged: if (visible) { text = ""; forceActiveFocus() }   // empty, and ready to type without a click
                                onAccepted: page.connect(row.n.ssid, text)
                                Text { textFormat: Text.PlainText; visible: !pw.text; anchors.verticalCenter: parent.verticalCenter; text: I18n.t("Password"); color: Theme.dim; font: pw.font }
                            }
                        }
                        SettingsButton { label: I18n.t("Join"); selected: true; onClicked: page.connect(row.n.ssid, pw.text) }
                        SettingsButton { label: I18n.t("Cancel"); onClicked: page.asking = "" }
                    }
                }
            }
        }
    }
}
