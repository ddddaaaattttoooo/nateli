import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell.Io

SettingsPage {
    id: page
    title: I18n.t("Language and input")
    property var locales: []   // [{code, name, native}]
    Process {
        running: true
        // Every UTF-8 locale glibc knows, with its English name from the locale source files.
        command: ["sh", "-c", "grep -oE '^#?[a-z]{2,3}_[A-Z]{2}(@[a-z]+)?\\.UTF-8' /etc/default/libc-locales | tr -d '#' | sort -u | while read l; do f=/usr/share/i18n/locales/${l%.UTF-8}; n=$(sed -n 's/^language *\"\\(.*\\)\"/\\1/p' \"$f\" 2>/dev/null | head -n1); t=$(sed -n 's/^territory *\"\\(.*\\)\"/\\1/p' \"$f\" 2>/dev/null | head -n1); echo \"$l|$n|$t\"; done"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = []
                for (const line of text.split("\n")) {
                    const f = line.split("|")
                    if (f.length < 3) continue
                    const loc = Qt.locale(f[0].replace(".UTF-8", ""))
                    out.push({code: f[0], name: (f[1] || f[0]) + (f[2] ? " (" + f[2] + ")" : ""), native: loc.nativeLanguageName})
                }
                page.locales = out
            }
        }
    }
    Text { textFormat: Text.PlainText; text: I18n.t("System language"); color: Theme.fg; font.family: Theme.font; font.pixelSize: 15 }
    Text { textFormat: Text.PlainText; text: I18n.t("Current: ") + (page.value("locale", "") || I18n.t("not set")) + I18n.t(". Changes apply after logging out."); color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
    TextField {
        id: search
        Layout.preferredWidth: 360
        placeholderText: I18n.t("Type a language or country, e.g. Georgian")
        color: Theme.fg
        placeholderTextColor: Theme.dim
        font.family: Theme.font
        background: Rectangle { color: Theme.bgAlt; border.color: Theme.border; radius: 4 * Theme.round }
    }
    ListView {
        Layout.fillWidth: true
        Layout.preferredHeight: 200
        clip: true
        spacing: 2
        model: search.text.length < 2 ? [] : page.locales.filter(l => {
            const q = search.text.toLowerCase()
            return l.name.toLowerCase().includes(q) || l.code.toLowerCase().includes(q) || (l.native || "").toLowerCase().includes(q)
        }).slice(0, 50)
        delegate: Rectangle {
            required property var modelData
            width: ListView.view.width
            height: 34
            radius: 4 * Theme.round
            color: rowMouse.containsMouse ? Theme.bgAlt : "transparent"
            Text { textFormat: Text.PlainText; anchors.left: parent.left; anchors.leftMargin: 10; anchors.verticalCenter: parent.verticalCenter; text: modelData.name + (modelData.native ? "  ·  " + modelData.native : ""); color: Theme.fg; font.family: Theme.font; font.pixelSize: Theme.fontSize }
            Text { textFormat: Text.PlainText; anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter; text: modelData.code; color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
            MouseArea { id: rowMouse; anchors.fill: parent; hoverEnabled: true; onClicked: page.run(["nateli-ctl", "locale", modelData.code]) }
        }
    }
    Text { textFormat: Text.PlainText; text: I18n.t("Input methods"); color: Theme.fg; font.family: Theme.font; font.pixelSize: 15; Layout.topMargin: 10 }
    Repeater {
        model: [{code:"zh", name:I18n.t("Chinese")}, {code:"ja", name:I18n.t("Japanese")}, {code:"ko", name:I18n.t("Korean")}, {code:"vi", name:I18n.t("Vietnamese")}, {code:"m17n", name:I18n.t("Other languages (m17n)")}]
        RowLayout {
            required property var modelData
            Layout.fillWidth: true
            Text { textFormat: Text.PlainText; Layout.fillWidth: true; text: parent.modelData.name; color: Theme.fg; font.family: Theme.font; font.pixelSize: Theme.fontSize }
            SettingsButton { label: I18n.t("Add"); onClicked: page.run(["nateli-ctl", "inputmethod", "add", parent.modelData.code]) }
            SettingsButton { label: I18n.t("Remove"); onClicked: page.run(["nateli-ctl", "inputmethod", "remove", parent.modelData.code]) }
        }
    }
    Item { Layout.fillHeight: true }   // keeps everything at the top
}
