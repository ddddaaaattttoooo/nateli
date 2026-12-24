import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

// Accessibility: bigger text (shell and apps in one switch), high contrast colors, screen reader (Orca).
SettingsPage {
    id: page
    title: I18n.t("Accessibility")
    readonly property bool big: ShellState.fontSize >= 14
    property string theme: ""
    property bool reader: false

    Process {
        id: read
        running: true
        command: ["sh", "-c", "nateli-theme current; command -v orca >/dev/null && echo reader"]
        stdout: StdioCollector {
            onStreamFinished: {
                const l = text.split("\n")
                page.theme = l[0].trim()
                page.reader = l.includes("reader")
            }
        }
    }
    onMessageChanged: if (message !== I18n.t("Applying…") && message !== I18n.t("Still applying the last change, wait a moment…")) read.running = true

    function setBig(on) {
        ShellState.together(() => { ShellState.fontSize = on ? 14 : 11; ShellState.barSize = on ? 34 : 28 })
        // GTK and Qt apps; a desktop's own settings take over on KDE/XFCE/LXQt/Cinnamon.
        Quickshell.execDetached(["nateli-look", "set", "bigtext", on ? "on" : "off"])
    }

    component Row: RowLayout {
        property alias label: l.text
        property alias desc: d.text
        default property alias buttons: b.data
        Layout.fillWidth: true
        spacing: 12
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            Text { textFormat: Text.PlainText; id: l; color: Theme.fg; font.family: Theme.font; font.pixelSize: Theme.fontSize }
            Text { textFormat: Text.PlainText; id: d; Layout.fillWidth: true; wrapMode: Text.WordWrap; color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
        }
        RowLayout { id: b; spacing: 8 }
    }

    Row {
        label: I18n.t("Bigger text")
        desc: I18n.t("Larger text in the bar, menus, Settings and apps, and a taller bar.")
        SettingsButton { label: I18n.t("Off"); selected: !page.big; onClicked: page.setBig(false) }
        SettingsButton { label: I18n.t("On"); selected: page.big; onClicked: page.setBig(true) }
    }
    Row {
        label: I18n.t("High contrast")
        desc: I18n.t("Black and white with yellow highlights, for everything that follows the Nateli theme.")
        SettingsButton { label: I18n.t("Off"); selected: page.theme !== "contrast"; onClicked: if (page.theme === "contrast") page.run(["nateli-theme", "set", "mono"]) }
        SettingsButton { label: I18n.t("On"); selected: page.theme === "contrast"; onClicked: page.run(["nateli-theme", "set", "contrast"]) }
    }
    Row {
        label: I18n.t("Screen reader")
        desc: I18n.t("Orca reads the screen aloud and starts right away and at every login when enabled.")
        SettingsButton { label: I18n.t("Off"); selected: !page.reader; onClicked: if (page.reader) page.run(["sh", "-c", 'pkill -u "$(id -u)" -x orca; rm -f "${XDG_CONFIG_HOME:-$HOME/.config}/autostart/nateli-orca.desktop"; nateli-ctl extras remove screenreader']) }
        SettingsButton { label: I18n.t("On"); selected: page.reader; onClicked: if (!page.reader) page.run(["sh", "-c", 'nateli-ctl extras install screenreader && f="${XDG_CONFIG_HOME:-$HOME/.config}/autostart/nateli-orca.desktop" && mkdir -p "${f%/*}" && printf "[Desktop Entry]\\nType=Application\\nName=Screen Reader\\nExec=orca\\n" > "$f" && { pgrep -u "$(id -u)" -x orca >/dev/null || setsid -f orca >/dev/null 2>&1; }']) }
    }
    Item { Layout.fillHeight: true }
}
