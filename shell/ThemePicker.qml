import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

// Theme swatches: one round chip per installed theme (its background with accent + colour dots).
// Clicking runs `nateli-theme set`; the shell, rofi, kitty, GTK and Qt follow at once.
ColumnLayout {
    id: picker
    property string current: ""
    property var themes: []      // [{ id, name, bg, fg, accent, red, green, blue }]
    property bool showTitle: true
    spacing: 8

    function reload(): void { scan.running = true }

    Process {
        id: scan
        running: true
        command: ["sh", "-c", "for f in /usr/share/nateli/themes/*.theme \"${XDG_DATA_HOME:-$HOME/.local/share}\"/nateli/themes/*.theme; do [ -f \"$f\" ] || continue; " +
            "g() { sed -n \"s/^$1=\\\"\\{0,1\\}\\([^\\\"]*\\)\\\"\\{0,1\\}$/\\1/p\" \"$f\" | tail -1; }; " +
            "echo \"$(basename \"$f\" .theme)|$(g name)|$(g bg)|$(g fg)|$(g accent)|$(g red)|$(g green)|$(g blue)\"; done; echo \"current|$(nateli-theme current)\""]
        stdout: StdioCollector {
            onStreamFinished: {
                const list = []
                for (const line of text.trim().split("\n")) {
                    const p = line.split("|")
                    if (p[0] === "current") { picker.current = p[1]; continue }
                    if (p.length === 8 && !list.some(t => t.id === p[0]))
                        list.push({ id: p[0], name: p[1] || p[0], bg: p[2], fg: p[3], accent: p[4], red: p[5], green: p[6], blue: p[7] })
                }
                picker.themes = list
            }
        }
    }

    Text { textFormat: Text.PlainText; visible: picker.showTitle; text: I18n.t("Theme"); font.family: Theme.font; font.pixelSize: 12; font.bold: true; color: Theme.fg }
    Flow {
        Layout.fillWidth: true
        spacing: 10
        Repeater {
            model: picker.themes
            Column {
                required property var modelData
                spacing: 4
                width: 58
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 46; height: 46; radius: 23 * Theme.round
                    color: modelData.bg
                    border.width: picker.current === modelData.id ? 3 : 1
                    border.color: picker.current === modelData.id ? Theme.accent : Theme.border
                    Rectangle { anchors.centerIn: parent; width: 18; height: 18; radius: 9 * Theme.round; color: modelData.accent }
                    Row {
                        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 5 }
                        spacing: 2
                        Repeater {
                            model: [modelData.red, modelData.green, modelData.blue]
                            Rectangle { required property var modelData; width: 5; height: 5; radius: 2.5; color: modelData }
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            picker.current = parent.parent.modelData.id
                            Quickshell.execDetached(["nateli-theme", "set", picker.current])
                        }
                    }
                }
                Text {
                    textFormat: Text.PlainText
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                    text: modelData.name.replace(/^Nateli /, "")
                    font.family: Theme.font; font.pixelSize: 9
                    color: picker.current === modelData.id ? Theme.fg : Theme.dim
                }
            }
        }
    }
}
