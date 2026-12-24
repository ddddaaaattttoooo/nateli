import QtQuick
import QtQuick.Layouts
import Quickshell.Io

// Compact Wi-Fi list for the control center: nearby networks, tap to connect, password inline.
ColumnLayout {
    id: list
    spacing: 4
    property var networks: []       // [{ssid, signal, secure, inUse}]
    property var known: []
    property string asking: ""
    property string error: ""
    property bool busy: false
    signal changed()

    function fields(line) {
        const out = [""]
        for (let i = 0; i < line.length; i++) {
            if (line[i] === "\\" && i + 1 < line.length) out[out.length - 1] += line[++i]
            else if (line[i] === ":") out.push("")
            else out[out.length - 1] += line[i]
        }
        return out
    }
    function rescan() { scan.running = true; saved.running = true }
    Component.onCompleted: rescan()
    Timer { interval: 8000; repeat: true; running: list.visible; onTriggered: list.rescan() }

    Process {
        id: scan
        command: ["nmcli", "-t", "-f", "IN-USE,SSID,SIGNAL,SECURITY", "device", "wifi", "list", "--rescan", "auto"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (list.asking !== "") return   // a new list would empty the password box while someone types
                const best = ({})
                for (const line of text.split("\n")) {
                    const f = list.fields(line)
                    if (f.length < 4 || !f[1]) continue
                    const n = { ssid: f[1], signal: parseInt(f[2]) || 0, secure: f[3] !== "" && f[3] !== "--", inUse: f[0] === "*" }
                    if (!best[n.ssid] || n.inUse || n.signal > best[n.ssid].signal) best[n.ssid] = n
                }
                list.networks = Object.values(best).sort((a, b) => (b.inUse - a.inUse) || (b.signal - a.signal)).slice(0, 12)
            }
        }
    }
    Process {
        id: saved
        command: ["nmcli", "-t", "-f", "NAME,TYPE", "connection", "show"]
        stdout: StdioCollector {
            onStreamFinished: list.known = text.split("\n").map(l => list.fields(l)).filter(f => f[1] === "802-11-wireless").map(f => f[0])
        }
    }
    // Password on stdin, never as an argument (visible in ps).
    Process {
        id: join
        property string ssid
        property string pass
        stdinEnabled: true
        command: ["nateli-wifi-join", ssid]
        stderr: StdioCollector { id: joinErr }
        onStarted: { write(pass + "\n"); pass = "" }
        onExited: code => {
            list.busy = false
            list.error = code === 0 ? "" : (joinErr.text.trim().replace(/^Error: /, "") || I18n.t("Could not connect"))
            list.rescan(); list.changed()
        }
    }
    function connect(ssid, pass) {
        if (join.running) return
        asking = ""; error = ""; busy = true
        join.ssid = ssid; join.pass = pass; join.running = true
    }
    Process { id: down; onExited: { list.rescan(); list.changed() } }

    Text {
        textFormat: Text.PlainText
        visible: list.networks.length === 0
        text: I18n.t("Looking for networks…")
        color: Theme.dim; font.family: Theme.font; font.pixelSize: 11
    }
    Repeater {
        model: list.networks
        Rectangle {
            id: row
            required property var modelData
            readonly property var n: modelData
            readonly property bool open: list.asking === n.ssid
            Layout.fillWidth: true
            implicitHeight: open ? 76 : 38
            radius: 8 * Theme.round
            color: n.inUse ? Theme.bgAlt : (rowHover.containsMouse ? Theme.bgAlt : "transparent")
            Behavior on implicitHeight { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
            MouseArea {
                id: rowHover
                anchors { left: parent.left; right: parent.right; top: parent.top }
                height: 38
                hoverEnabled: true
                onClicked: {
                    if (row.n.inUse) { down.command = ["nmcli", "connection", "down", "id", row.n.ssid]; down.running = true }
                    else if (row.n.secure && !list.known.includes(row.n.ssid)) list.asking = list.asking === row.n.ssid ? "" : row.n.ssid
                    else list.connect(row.n.ssid, "")
                }
            }
            RowLayout {
                anchors { left: parent.left; right: parent.right; top: parent.top; leftMargin: 10; rightMargin: 10 }
                height: 38
                spacing: 8
                Text {
                    textFormat: Text.PlainText
                    text: row.n.signal > 75 ? "󰤨" : row.n.signal > 50 ? "󰤥" : row.n.signal > 25 ? "󰤢" : "󰤟"
                    color: Theme.fg; font.family: Theme.font; font.pixelSize: 14
                }
                Text {
                    textFormat: Text.PlainText
                    Layout.fillWidth: true
                    text: row.n.ssid
                    color: Theme.fg; font.family: Theme.font; font.pixelSize: 12; font.bold: row.n.inUse
                    elide: Text.ElideRight
                }
                Text {
                    textFormat: Text.PlainText
                    text: row.n.inUse ? I18n.t("Connected") : (list.busy && join.ssid === row.n.ssid) ? I18n.t("Connecting…")
                          : list.known.includes(row.n.ssid) ? I18n.t("Saved") : row.n.secure ? "󰌾" : ""
                    color: Theme.dim; font.family: Theme.font; font.pixelSize: 11
                }
            }
            RowLayout {
                visible: row.open
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 6; leftMargin: 10 }
                height: 32
                spacing: 6
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 30; radius: 6 * Theme.round
                    color: Theme.bg; border.color: Theme.border
                    TextInput {
                        id: pw
                        anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
                        verticalAlignment: TextInput.AlignVCenter
                        echoMode: TextInput.Password
                        color: Theme.fg; font.family: Theme.font; font.pixelSize: 12
                        focus: row.open
                        onVisibleChanged: if (visible) { text = ""; forceActiveFocus() }   // empty, and ready to type without a click
                        onAccepted: list.connect(row.n.ssid, text)
                        Text { textFormat: Text.PlainText; visible: !pw.text; anchors.verticalCenter: parent.verticalCenter; text: I18n.t("Password"); color: Theme.dim; font: pw.font }
                    }
                }
                Rectangle {
                    implicitWidth: 64; implicitHeight: 30; radius: 6 * Theme.round
                    color: Theme.accent
                    Text { textFormat: Text.PlainText; anchors.centerIn: parent; text: I18n.t("Join"); color: Theme.bg; font.family: Theme.font; font.pixelSize: 12 }
                    MouseArea { anchors.fill: parent; onClicked: list.connect(row.n.ssid, pw.text) }
                }
            }
        }
    }
    Text {
        textFormat: Text.PlainText
        visible: list.error !== ""
        Layout.fillWidth: true
        text: list.error
        wrapMode: Text.Wrap
        color: Theme.fg; font.family: Theme.font; font.pixelSize: 11
    }
}
