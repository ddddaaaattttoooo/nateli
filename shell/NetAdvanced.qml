import QtQuick
import QtQuick.Layouts
import Quickshell.Io

// Advanced options for one saved connection (Settings > Network): DNS, IP address, private Wi-Fi address,
// metered, auto-connect, Wi-Fi power saving. Saved with nmcli, then the connection restarts.
Rectangle {
    id: adv
    property string conn: ""
    property bool wifi: true
    signal done(string error)

    Layout.fillWidth: true
    implicitHeight: col.implicitHeight + 24
    radius: 10 * Theme.round
    color: Theme.bgAlt; border.color: Theme.border

    readonly property var dnsChoices: [
        { id: "auto", name: I18n.t("Automatic"), v4: "", v6: "" },
        { id: "cloudflare", name: "Cloudflare", v4: "1.1.1.1,1.0.0.1", v6: "2606:4700:4700::1111,2606:4700:4700::1001" },
        { id: "quad9", name: "Quad9", v4: "9.9.9.9,149.112.112.112", v6: "2620:fe::fe,2620:fe::9" },
        { id: "google", name: "Google", v4: "8.8.8.8,8.8.4.4", v6: "2001:4860:4860::8888,2001:4860:4860::8844" },
        { id: "adguard", name: I18n.t("AdGuard (blocks ads)"), v4: "94.140.14.14,94.140.15.15", v6: "2a10:50c0::ad1:ff,2a10:50c0::ad2:ff" },
        { id: "custom", name: I18n.t("Custom"), v4: "", v6: "" }
    ]
    property string dns: "auto"
    property string customDns: ""
    property bool manualIp: false
    property string address: ""     // 192.168.1.50/24
    property string gateway: ""
    property string mac: "permanent"
    property bool metered: false
    property bool autoconnect: true
    property bool powersaveOff: false
    property bool loaded: false

    function fields(line) {
        const out = [""]
        for (let i = 0; i < line.length; i++) {
            if (line[i] === "\\" && i + 1 < line.length) out[out.length - 1] += line[++i]
            else if (line[i] === ":") out.push("")
            else out[out.length - 1] += line[i]
        }
        return out
    }
    onConnChanged: if (conn) { loaded = false; read.running = true }
    Component.onCompleted: if (conn) read.running = true

    Process {
        id: read
        command: ["nmcli", "-t", "-f", "ipv4.method,ipv4.addresses,ipv4.gateway,ipv4.dns,ipv4.ignore-auto-dns,connection.metered,connection.autoconnect"
                  + (adv.wifi ? ",802-11-wireless.cloned-mac-address,802-11-wireless.powersave" : ""), "connection", "show", "id", adv.conn]
        stdout: StdioCollector {
            onStreamFinished: {
                const v = ({})
                for (const l of text.split("\n")) { const f = adv.fields(l); if (f.length >= 2) v[f[0]] = f.slice(1).join(":") }
                adv.manualIp = v["ipv4.method"] === "manual"
                adv.address = (v["ipv4.addresses"] || "").split(",")[0].trim()
                adv.gateway = v["ipv4.gateway"] === "--" ? "" : (v["ipv4.gateway"] || "")
                const d = (v["ipv4.dns"] || "").replace(/ /g, "")
                const hit = adv.dnsChoices.find(c => c.v4 && c.v4 === d)
                adv.dns = hit ? hit.id : (d && d !== "--" && v["ipv4.ignore-auto-dns"] === "yes") ? "custom" : "auto"
                adv.customDns = adv.dns === "custom" ? d : ""
                adv.metered = v["connection.metered"] === "yes"
                adv.autoconnect = v["connection.autoconnect"] !== "no"
                const m = v["802-11-wireless.cloned-mac-address"] || ""
                adv.mac = m === "random" || m === "stable" ? m : "permanent"
                // Nateli turns power saving off by default (0 = default), so only 3 means on.
                adv.powersaveOff = !/^(3|enable)/.test(v["802-11-wireless.powersave"] || "")
                adv.loaded = true
            }
        }
    }
    Process {
        id: save
        stderr: StdioCollector { id: saveErr }
        onExited: code => adv.done(code === 0 ? "" : (saveErr.text.trim().replace(/^Error: /, "") || I18n.t("Could not save")))
    }
    function valid() {
        const ip4 = /^(\d{1,3}\.){3}\d{1,3}$/
        if (dns === "custom" && !customDns.split(",").every(x => ip4.test(x.trim()) || /^[0-9a-fA-F:]+$/.test(x.trim()))) return I18n.t("DNS: type addresses like 1.1.1.1, separated by commas")
        if (manualIp && !/^(\d{1,3}\.){3}\d{1,3}\/\d{1,2}$/.test(address)) return I18n.t("IP address: type it like 192.168.1.50/24")
        if (manualIp && gateway && !ip4.test(gateway)) return I18n.t("Gateway: type it like 192.168.1.1")
        return ""
    }
    function apply() {
        const err = valid()
        if (err) { adv.done(err); return }
        const c = dnsChoices.find(x => x.id === dns)
        const v4 = dns === "custom" ? customDns.split(",").map(x => x.trim()).filter(x => x.includes(".")).join(",") : c.v4
        const v6 = dns === "custom" ? customDns.split(",").map(x => x.trim()).filter(x => x.includes(":")).join(",") : c.v6
        let args = ["nmcli", "connection", "modify", "id", conn,
                    "ipv4.dns", v4, "ipv4.ignore-auto-dns", dns === "auto" ? "no" : "yes",
                    "ipv6.dns", v6, "ipv6.ignore-auto-dns", dns === "auto" ? "no" : "yes",
                    "connection.metered", metered ? "yes" : "unknown",
                    "connection.autoconnect", autoconnect ? "yes" : "no"]
        args = args.concat(manualIp ? ["ipv4.method", "manual", "ipv4.addresses", address, "ipv4.gateway", gateway]
                                    : ["ipv4.method", "auto", "ipv4.addresses", "", "ipv4.gateway", ""])
        if (wifi) args = args.concat(["802-11-wireless.cloned-mac-address", mac, "802-11-wireless.powersave", powersaveOff ? "2" : "3"])
        // Restart the connection so the change takes effect now.
        save.command = ["sh", "-c", '"$@" && nmcli connection up id "$5" >/dev/null', "sh"].concat(args)
        save.running = true
    }

    component Choice: SettingsButton { implicitWidth: Math.max(70, implicitHeight + label.length * 7) }
    component Field: Rectangle {
        property alias text: input.text
        property string hint
        Layout.fillWidth: true
        implicitHeight: 34; radius: 6 * Theme.round
        color: Theme.bg; border.color: Theme.border
        TextInput {
            id: input
            anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
            verticalAlignment: TextInput.AlignVCenter
            color: Theme.fg; font.family: Theme.font; font.pixelSize: Theme.fontSize
            Text { textFormat: Text.PlainText; visible: !input.text; anchors.verticalCenter: parent.verticalCenter; text: parent.parent.hint; color: Theme.dim; font: input.font }
        }
    }

    ColumnLayout {
        id: col
        visible: adv.loaded
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
        spacing: 8
        Text { textFormat: Text.PlainText; text: I18n.t("Advanced: ") + adv.conn; color: Theme.fg; font.family: Theme.font; font.pixelSize: 15 }

        Text { textFormat: Text.PlainText; text: I18n.t("DNS (who turns names into addresses)"); color: Theme.dim; font.family: Theme.font; font.pixelSize: 11 }
        Flow {
            Layout.fillWidth: true; spacing: 6
            Repeater {
                model: adv.dnsChoices
                Choice { required property var modelData; label: modelData.name; selected: adv.dns === modelData.id; onClicked: adv.dns = modelData.id }
            }
        }
        Field { visible: adv.dns === "custom"; hint: "1.1.1.1, 9.9.9.9"; text: adv.customDns; onTextChanged: adv.customDns = text }

        Text { textFormat: Text.PlainText; text: I18n.t("IP address"); color: Theme.dim; font.family: Theme.font; font.pixelSize: 11 }
        RowLayout {
            spacing: 6
            Choice { label: I18n.t("Automatic"); selected: !adv.manualIp; onClicked: adv.manualIp = false }
            Choice { label: I18n.t("Manual"); selected: adv.manualIp; onClicked: adv.manualIp = true }
        }
        RowLayout {
            visible: adv.manualIp
            Layout.fillWidth: true; spacing: 6
            Field { hint: I18n.t("Address, like 192.168.1.50/24"); text: adv.address; onTextChanged: adv.address = text }
            Field { hint: I18n.t("Gateway, like 192.168.1.1"); text: adv.gateway; onTextChanged: adv.gateway = text }
        }

        Text { textFormat: Text.PlainText; visible: adv.wifi; text: I18n.t("Private Wi-Fi address (hides your device from the network owner)"); color: Theme.dim; font.family: Theme.font; font.pixelSize: 11 }
        Flow {
            visible: adv.wifi
            Layout.fillWidth: true; spacing: 6
            Choice { label: I18n.t("Off (real address)"); selected: adv.mac === "permanent"; onClicked: adv.mac = "permanent" }
            Choice { label: I18n.t("Private, same on this network"); selected: adv.mac === "stable"; onClicked: adv.mac = "stable" }
            Choice { label: I18n.t("New each time"); selected: adv.mac === "random"; onClicked: adv.mac = "random" }
        }

        Flow {
            Layout.fillWidth: true; spacing: 6
            Choice { label: adv.autoconnect ? I18n.t("Connect automatically: on") : I18n.t("Connect automatically: off"); selected: adv.autoconnect; onClicked: adv.autoconnect = !adv.autoconnect }
            Choice { label: adv.metered ? I18n.t("Metered (limited data): on") : I18n.t("Metered (limited data): off"); selected: adv.metered; onClicked: adv.metered = !adv.metered }
            Choice { visible: adv.wifi; label: adv.powersaveOff ? I18n.t("Wi-Fi power saving: off") : I18n.t("Wi-Fi power saving: on"); selected: !adv.powersaveOff; onClicked: adv.powersaveOff = !adv.powersaveOff }
        }
        Text {
            textFormat: Text.PlainText
            visible: adv.wifi
            Layout.fillWidth: true
            text: I18n.t("Power saving off gives steadier ping in games and fixes drops on some cards, but uses a bit more battery.")
            wrapMode: Text.Wrap
            color: Theme.dim; font.family: Theme.font; font.pixelSize: 11
        }
        RowLayout {
            spacing: 8
            SettingsButton { label: save.running ? I18n.t("Saving…") : I18n.t("Save"); selected: true; onClicked: if (!save.running) adv.apply() }
            SettingsButton { label: I18n.t("Close"); onClicked: adv.done("") }
        }
    }
}
