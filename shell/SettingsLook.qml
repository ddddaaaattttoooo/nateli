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
    // Installed icon and cursor themes (Settings > Look > Icons and cursor).
    property var iconThemes: []
    property var cursorThemes: []
    Process { running: true; command: ["nateli-look", "list", "icons"]; stdout: StdioCollector { onStreamFinished: page.iconThemes = text.trim().split("\n").filter(x => x) } }
    Process { running: true; command: ["nateli-look", "list", "cursors"]; stdout: StdioCollector { onStreamFinished: page.cursorThemes = text.trim().split("\n").filter(x => x) } }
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

            Heading { Layout.topMargin: 0; text: "Ready-made looks" }
            Flow {
                Layout.fillWidth: true; spacing: 8
                Repeater {
                    model: [{id: "minimal", n: "Minimal"}, {id: "islands", n: "Floating islands"}, {id: "glass", n: "Glass"}, {id: "classic", n: "Classic"}, {id: "vertical", n: "Vertical"}]
                    SettingsButton { required property var modelData; label: modelData.n; onClicked: page.run(["nateli-setup", "look", modelData.id]) }
                }
                SettingsButton { label: "Undo"; onClicked: page.run(["nateli-setup", "undo"]) }
            }
            Text {
                Layout.fillWidth: true; wrapMode: Text.Wrap
                text: "Changes the bar, corners, gaps and colors at once. Your wallpaper and keys stay."
                color: Theme.dim; font.family: Theme.font; font.pixelSize: 10
            }

            Heading { text: "Wallpaper" }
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
                        width: 176; height: 99; radius: 10 * Theme.round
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

            RowLayout {
                spacing: 8
                SettingsButton {
                    label: "Colors from this wallpaper"
                    enabled: (page.look.wallpaper ?? "") !== ""
                    // matugen is optional: the first time, a terminal installs it (asks for your password).
                    onClicked: Quickshell.execDetached(["sh", "-c",
                        'if command -v matugen >/dev/null; then nateli-theme wallpaper "$1"; else nateli-terminal -e sh -c \'sudo xbps-install -Syu xbps && sudo xbps-install -yu matugen && nateli-theme wallpaper "$1"; echo; read -p "Press Enter to close" x\' sh "$1"; fi',
                        "sh", page.look.wallpaper])
                }
                Text { text: "Makes a theme from it (back to any other in Themes)."; color: Theme.dim; font.family: Theme.font; font.pixelSize: 10 }
            }
            RowLayout {
                spacing: 8
                Text { Layout.preferredWidth: 90; text: "Slideshow"; color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                Repeater {
                    model: [{id: "off", n: "Off"}, {id: "10", n: "10 min"}, {id: "30", n: "30 min"}, {id: "60", n: "1 hour"}]
                    SettingsButton { required property var modelData; label: modelData.n; selected: (page.look.slideshow ?? "off") === modelData.id; onClicked: page.run(["nateli-look", "set", "slideshow", modelData.id]) }
                }
            }
            RowLayout {
                spacing: 8
                Text { Layout.preferredWidth: 90; text: "Lock screen"; color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                Repeater {
                    model: [{id: "black", n: "Black"}, {id: "wallpaper", n: "Wallpaper"}]
                    SettingsButton { required property var modelData; label: modelData.n; selected: (page.look.lock ?? "black") === modelData.id; onClicked: page.run(["nateli-look", "set", "lock", modelData.id]) }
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
            RowLayout {
                spacing: 8
                Text { Layout.preferredWidth: 90; text: "Workspaces"; color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                Repeater {
                    model: [{id: "numbers", n: "Numbers"}, {id: "dots", n: "Dots"}]
                    SettingsButton { required property var modelData; label: modelData.n; selected: ShellState.workspaceStyle === modelData.id; onClicked: ShellState.workspaceStyle = modelData.id }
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

            Heading { text: "Text and corners" }
            RowLayout {
                spacing: 8
                Text { Layout.preferredWidth: 90; text: "Font"; color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                Repeater {
                    model: ["Hack", "JetBrains Mono", "Fira Code", "Inter", "Noto Sans", "DejaVu Sans", "Cantarell"].filter(f => f === "Hack" || Qt.fontFamilies().includes(f))
                    SettingsButton { required property string modelData; label: modelData; selected: Theme.font === modelData; onClicked: ShellState.font = modelData === "Hack" ? "" : modelData }
                }
            }
            RowLayout {
                spacing: 8
                Text { Layout.preferredWidth: 90; text: "Other font"; color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                Rectangle {
                    implicitWidth: 220; implicitHeight: 34; radius: 4 * Theme.round
                    color: Theme.bg; border.color: Theme.border
                    TextInput {
                        id: fontName
                        anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                        verticalAlignment: TextInput.AlignVCenter
                        color: Theme.fg; font.family: Theme.font; font.pixelSize: Theme.fontSize
                    }
                }
                SettingsButton {
                    label: "Use"
                    enabled: Qt.fontFamilies().includes(fontName.text.trim())
                    onClicked: ShellState.font = fontName.text.trim()
                }
            }
            RowLayout {
                spacing: 8
                Text { Layout.preferredWidth: 90; text: "Size"; color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                Repeater {
                    model: [10, 11, 12, 13, 14]
                    SettingsButton { required property int modelData; implicitWidth: 56; label: String(modelData); selected: ShellState.fontSize === modelData; onClicked: ShellState.fontSize = modelData }
                }
            }
            RowLayout {
                spacing: 8
                Text { Layout.preferredWidth: 90; text: "Corners"; color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                Repeater {
                    model: [{r: 0, n: "Sharp"}, {r: 0.5, n: "Slight"}, {r: 1, n: "Round"}, {r: 1.5, n: "Rounder"}]
                    SettingsButton { required property var modelData; label: modelData.n; selected: ShellState.round === modelData.r; onClicked: ShellState.round = modelData.r }
                }
            }
            Text { text: "For the shell: bar, panels, settings. Apps keep their own fonts."; color: Theme.dim; font.family: Theme.font; font.pixelSize: 10 }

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
            Heading { text: "Icons and cursor" }
            RowLayout {
                spacing: 8
                Text { Layout.preferredWidth: 90; Layout.alignment: Qt.AlignTop; text: "Icons"; color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                Flow {
                    Layout.fillWidth: true; spacing: 8
                    Repeater {
                        model: page.iconThemes
                        SettingsButton { required property string modelData; label: modelData; selected: page.look.icons === modelData; onClicked: page.run(["nateli-look", "set", "icons", modelData]) }
                    }
                }
            }
            RowLayout {
                spacing: 8
                Text { Layout.preferredWidth: 90; Layout.alignment: Qt.AlignTop; text: "Cursor"; color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                Flow {
                    Layout.fillWidth: true; spacing: 8
                    Repeater {
                        model: page.cursorThemes
                        SettingsButton { required property string modelData; label: modelData; selected: page.look.cursor === modelData; onClicked: page.run(["nateli-look", "set", "cursor", modelData]) }
                    }
                }
            }
            Text {
                Layout.fillWidth: true; wrapMode: Text.Wrap
                text: "Install more with xbps (for example papirus-icon-theme). Some apps pick up a new theme after restarting them."
                color: Theme.dim; font.family: Theme.font; font.pixelSize: 10
            }

            Heading { text: "Fullscreen games" }
            RowLayout {
                spacing: 8
                Text { Layout.preferredWidth: 90; text: "Tearing"; color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                Repeater {
                    model: [{id: "on", n: "On"}, {id: "off", n: "Off"}]
                    SettingsButton { required property var modelData; label: modelData.n; selected: page.look.tear === modelData.id; onClicked: page.run(["nateli-look", "set", "tear", modelData.id]) }
                }
            }
            Text {
                Layout.fillWidth: true; wrapMode: Text.Wrap
                text: "Fullscreen games may tear for lower input lag; everything else stays tear-free. Sway only; other desktops handle fullscreen on their own."
                color: Theme.dim; font.family: Theme.font; font.pixelSize: 10
            }

            Heading { text: "Your setup" }
            RowLayout {
                spacing: 8
                SettingsButton { label: "Save"; onClicked: page.run(["nateli-setup", "export"]) }
                SettingsButton { label: "Load"; onClicked: page.run(["nateli-setup", "import"]) }
                SettingsButton { label: "Undo load"; onClicked: page.run(["nateli-setup", "undo"]) }
            }
            Text {
                Layout.fillWidth: true; wrapMode: Text.Wrap
                text: "Save puts your colors, wallpaper, bar, keys and these settings in nateli-setup.tar.gz in your home folder. Copy it to another Nateli, put it in the home folder there and press Load."
                color: Theme.dim; font.family: Theme.font; font.pixelSize: 10
            }

            Text {
                Layout.topMargin: 6
                text: "Colors are in Themes; clock, music and other desktop widgets in Toggles."
                color: Theme.dim; font.family: Theme.font; font.pixelSize: 10
            }
        }
    }
}
