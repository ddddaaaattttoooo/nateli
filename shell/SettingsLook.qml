import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

// Ricing on the window managers: wallpaper, bar position and style, window gaps and borders.
// Wallpaper, gaps and borders go through nateli-look (kept across logins); the bar is the shell's own.
SettingsPage {
    id: page
    title: "Look"
    property var look: ({wallpaper: "", gaps: "4", border: "1"})
    property var walls: []
    readonly property string picDir: Quickshell.env("HOME") + "/Pictures/Wallpapers"

    Process {
        id: read
        running: true
        command: ["nateli-look", "get"]
        stdout: StdioCollector {
            onStreamFinished: {
                const t = ({})
                for (const line of text.split("\n")) { const at = line.indexOf("="); if (at > 0) t[line.slice(0, at)] = line.slice(at + 1) }
                page.look = t
            }
        }
    }
    // Nateli's wallpapers plus the user's own in ~/Pictures/Wallpapers.
    Process {
        id: scan
        running: true
        command: ["sh", "-c", "mkdir -p \"$1\"; find /usr/share/backgrounds/nateli \"$1\" -maxdepth 1 -type f \\( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \\) 2>/dev/null | sort", "sh", page.picDir]
        stdout: StdioCollector { onStreamFinished: page.walls = text.trim().split("\n").filter(x => x) }
    }
    onMessageChanged: if (message === "") read.running = true

    component Heading: Text { Layout.topMargin: 10; color: Theme.fg; font.family: Theme.font; font.pixelSize: 15 }

    Flickable {
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        contentHeight: col.implicitHeight
        boundsBehavior: Flickable.StopAtBounds
        ColumnLayout {
            id: col
            width: parent.width
            spacing: 10

            Heading { Layout.topMargin: 0; text: "Wallpaper" }
            Text {
                Layout.fillWidth: true; wrapMode: Text.Wrap
                text: "Put your own pictures in " + page.picDir + " to see them here."
                color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize
            }
            Flow {
                Layout.fillWidth: true
                spacing: 10
                Repeater {
                    model: page.walls
                    Rectangle {
                        required property string modelData
                        readonly property bool current: page.look.wallpaper === modelData
                        width: 176; height: 99; radius: 10
                        color: Theme.bgAlt
                        border.width: current ? 3 : 1
                        border.color: current ? Theme.accent : Theme.border
                        clip: true
                        Image {
                            anchors { fill: parent; margins: parent.border.width }
                            source: "file://" + parent.modelData
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            sourceSize.width: 352; sourceSize.height: 198
                        }
                        MouseArea { anchors.fill: parent; onClicked: page.run(["nateli-look", "set", "wallpaper", parent.modelData]) }
                    }
                }
            }

            Heading { text: "Bar" }
            RowLayout {
                spacing: 8
                Text { Layout.preferredWidth: 90; text: "Position"; color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                Repeater {
                    model: [{id: "top", n: "Top"}, {id: "bottom", n: "Bottom"}, {id: "left", n: "Left"}, {id: "right", n: "Right"}]
                    SettingsButton { required property var modelData; label: modelData.n; selected: ShellState.barPosition === modelData.id; onClicked: ShellState.barPosition = modelData.id }
                }
            }
            RowLayout {
                spacing: 8
                Text { Layout.preferredWidth: 90; text: "Style"; color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                Repeater {
                    model: [{id: "solid", n: "Solid"}, {id: "floating", n: "Floating"}, {id: "clear", n: "See-through"}]
                    SettingsButton { required property var modelData; label: modelData.n; selected: ShellState.barStyle === modelData.id; onClicked: ShellState.barStyle = modelData.id }
                }
            }
            Text { text: "Super+B hides or shows the bar."; color: Theme.dim; font.family: Theme.font; font.pixelSize: 10 }

            Heading { text: "Clock" }
            RowLayout {
                spacing: 8
                Text { Layout.preferredWidth: 90; text: "Format"; color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                SettingsButton { label: "24-hour (21:05)"; selected: !ShellState.clock12h; onClicked: ShellState.clock12h = false }
                SettingsButton { label: "12-hour (9:05 PM)"; selected: ShellState.clock12h; onClicked: ShellState.clock12h = true }
            }
            RowLayout {
                spacing: 8
                Text { Layout.preferredWidth: 90; text: "Seconds"; color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                SettingsButton { label: "Hide"; selected: !ShellState.clockSeconds; onClicked: ShellState.clockSeconds = false }
                SettingsButton { label: "Show in the bar"; selected: ShellState.clockSeconds; onClicked: ShellState.clockSeconds = true }
            }
            RowLayout {
                spacing: 8
                Text { Layout.preferredWidth: 90; text: "Date"; color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                Repeater {
                    model: [{id: "full", n: "Thu 10 Dec"}, {id: "short", n: "10/12"}, {id: "none", n: "Off"}]
                    SettingsButton { required property var modelData; label: modelData.n; selected: ShellState.barDate === modelData.id; onClicked: ShellState.barDate = modelData.id }
                }
            }

            Heading { text: "Windows" }
            Text {
                Layout.fillWidth: true; wrapMode: Text.Wrap
                text: "Space between tiled windows and the border around them (Sway, River and Niri; driftwm windows float freely)."
                color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize
            }
            RowLayout {
                spacing: 8
                Text { Layout.preferredWidth: 90; text: "Gaps"; color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                Repeater {
                    model: ["0", "4", "8", "12", "20"]
                    SettingsButton { required property string modelData; implicitWidth: 56; label: modelData; selected: page.look.gaps === modelData; onClicked: page.run(["nateli-look", "set", "gaps", modelData]) }
                }
            }
            RowLayout {
                spacing: 8
                Text { Layout.preferredWidth: 90; text: "Border"; color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                Repeater {
                    model: ["0", "1", "2", "3", "5"]
                    SettingsButton { required property string modelData; implicitWidth: 56; label: modelData; selected: page.look.border === modelData; onClicked: page.run(["nateli-look", "set", "border", modelData]) }
                }
            }
            Text {
                Layout.topMargin: 6
                text: "Colors are in Themes; clock, music and other desktop widgets in Toggles."
                color: Theme.dim; font.family: Theme.font; font.pixelSize: 10
            }
        }
    }
}
