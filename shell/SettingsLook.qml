import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

// Ricing on the window managers: wallpaper, bar position and style, window gaps and borders.
// Wallpaper, gaps and borders go through nateli-look (kept across logins); the bar is the shell's own.
SettingsPage {
    id: page
    resetPage: "look"
    title: I18n.t("Look")
    property var look: ({wallpaper: "", gaps: "4", border: "1"})
    property var walls: []
    property var gallery: []
    property string galleryError: ""
    Process {
        id: galleryList
        command: ["nateli-look", "gallery"]
        stdout: StdioCollector { onStreamFinished: page.gallery = text.split("\n").filter(l => l.length > 0) }
        onExited: code => page.galleryError = code === 0 ? "" : I18n.t("Could not reach the gallery. Check the internet connection.")
    }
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

            Heading { Layout.topMargin: 0; text: I18n.t("Ready-made looks") }
            Flow {
                Layout.fillWidth: true; spacing: 8
                Repeater {
                    model: [{id: "minimal", n: I18n.t("Minimal")}, {id: "islands", n: I18n.t("Floating islands")}, {id: "glass", n: I18n.t("Glass")}, {id: "classic", n: I18n.t("Classic")}, {id: "vertical", n: I18n.t("Vertical")}]
                    SettingsButton { required property var modelData; label: modelData.n; onClicked: page.run(["nateli-setup", "look", modelData.id]) }
                }
                SettingsButton { label: I18n.t("Undo"); onClicked: page.run(["nateli-setup", "undo"]) }
            }
            Text {
                Layout.fillWidth: true; wrapMode: Text.Wrap
                text: I18n.t("Changes the bar, corners, gaps and colors at once. Your wallpaper and keys stay.")
                color: Theme.dim; font.family: Theme.font; font.pixelSize: 10
            }

            // Looks other people shared on GitHub (nateli-look gallery); loaded only when asked, it uses the internet.
            Heading { text: I18n.t("Shared looks") }
            Flow {
                Layout.fillWidth: true; spacing: 8
                SettingsButton { visible: page.gallery.length === 0; label: galleryList.running ? I18n.t("Loading…") : I18n.t("Show shared looks"); onClicked: galleryList.running = true }
                Repeater {
                    model: page.gallery
                    SettingsButton { required property string modelData; label: modelData; onClicked: page.run(["nateli-look", "install", modelData]) }
                }
            }
            Text {
                Layout.fillWidth: true; wrapMode: Text.Wrap
                text: page.galleryError || I18n.t("Full setups people shared: wallpaper, bar, colors and keys. Undo goes back.")
                color: Theme.dim; font.family: Theme.font; font.pixelSize: 10
            }

            Heading { text: I18n.t("Wallpaper") }
            Text {
                Layout.fillWidth: true; wrapMode: Text.Wrap
                text: I18n.t("Put your own pictures in ") + page.picDir + I18n.t(" to see them here.")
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
                    label: I18n.t("Colors from this wallpaper")
                    enabled: (page.look.wallpaper ?? "") !== ""
                    // matugen is optional: the first time, a terminal installs it (asks for your password).
                    onClicked: Quickshell.execDetached(["sh", "-c",
                        'if command -v matugen >/dev/null; then nateli-theme wallpaper "$1"; else nateli-terminal -e sh -c \'sudo xbps-install -Syu xbps && sudo xbps-install -yu matugen && nateli-theme wallpaper "$1"; echo; read -p "Press Enter to close" x\' sh "$1"; fi',
                        "sh", page.look.wallpaper])
                }
                Text { text: I18n.t("Makes a theme from it (back to any other in Themes)."); color: Theme.dim; font.family: Theme.font; font.pixelSize: 10 }
            }
            RowLayout {
                spacing: 8
                Text { Layout.preferredWidth: 130; elide: Text.ElideRight; text: I18n.t("Slideshow"); color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                Repeater {
                    model: [{id: "off", n: I18n.t("Off")}, {id: "10", n: I18n.t("10 min")}, {id: "30", n: I18n.t("30 min")}, {id: "60", n: I18n.t("1 hour")}]
                    SettingsButton { required property var modelData; label: modelData.n; selected: (page.look.slideshow ?? "off") === modelData.id; onClicked: page.run(["nateli-look", "set", "slideshow", modelData.id]) }
                }
            }
            RowLayout {
                spacing: 8
                Text { Layout.preferredWidth: 130; elide: Text.ElideRight; text: I18n.t("Lock screen"); color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                Repeater {
                    model: [{id: "black", n: I18n.t("Black")}, {id: "wallpaper", n: I18n.t("Wallpaper")}]
                    SettingsButton { required property var modelData; label: modelData.n; selected: (page.look.lock ?? "black") === modelData.id; onClicked: page.run(["nateli-look", "set", "lock", modelData.id]) }
                }
            }

            Heading { text: I18n.t("Bar") }
            RowLayout {
                spacing: 8
                Text { Layout.preferredWidth: 130; elide: Text.ElideRight; text: I18n.t("Position"); color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                Repeater {
                    model: [{id: "top", n: I18n.t("Top")}, {id: "bottom", n: I18n.t("Bottom")}, {id: "left", n: I18n.t("Left")}, {id: "right", n: I18n.t("Right")}]
                    SettingsButton { required property var modelData; label: modelData.n; selected: ShellState.barPosition === modelData.id; onClicked: ShellState.barPosition = modelData.id }
                }
            }
            RowLayout {
                spacing: 8
                Text { Layout.preferredWidth: 130; elide: Text.ElideRight; text: I18n.t("Style"); color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                Repeater {
                    model: [{id: "solid", n: I18n.t("Solid")}, {id: "floating", n: I18n.t("Floating")}, {id: "islands", n: I18n.t("Islands")}, {id: "clear", n: I18n.t("See-through")}]
                    SettingsButton { required property var modelData; label: modelData.n; selected: ShellState.barStyle === modelData.id; onClicked: ShellState.barStyle = modelData.id }
                }
            }
            RowLayout {
                spacing: 8
                Text { Layout.preferredWidth: 130; elide: Text.ElideRight; text: I18n.t("Workspaces"); color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                Repeater {
                    model: [{id: "numbers", n: I18n.t("Numbers")}, {id: "dots", n: I18n.t("Dots")}, {id: "icons", n: I18n.t("App icons")}]
                    SettingsButton { required property var modelData; label: modelData.n; selected: ShellState.workspaceStyle === modelData.id; onClicked: ShellState.workspaceStyle = modelData.id }
                }
            }
            RowLayout {
                spacing: 8
                Text { Layout.preferredWidth: 130; elide: Text.ElideRight; text: I18n.t("Size"); color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                Repeater {
                    model: [{v: 24, n: I18n.t("Small")}, {v: 28, n: I18n.t("Normal")}, {v: 34, n: I18n.t("Large")}]
                    SettingsButton { required property var modelData; label: modelData.n; selected: ShellState.barSize === modelData.v; onClicked: ShellState.barSize = modelData.v }
                }
            }
            RowLayout {
                spacing: 8
                Text { Layout.preferredWidth: 130; elide: Text.ElideRight; text: I18n.t("Edge gap"); color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                Repeater {
                    model: [{v: 2, n: I18n.t("Small")}, {v: 6, n: I18n.t("Normal")}, {v: 12, n: I18n.t("Large")}]
                    SettingsButton { required property var modelData; label: modelData.n; selected: ShellState.barMargin === modelData.v; onClicked: ShellState.barMargin = modelData.v }
                }
            }
            RowLayout {
                spacing: 8
                Text { Layout.preferredWidth: 130; elide: Text.ElideRight; text: I18n.t("Background"); color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                Repeater {
                    model: [{v: 1, n: I18n.t("Solid")}, {v: 0.85, n: "85%"}, {v: 0.7, n: "70%"}, {v: 0.5, n: "50%"}]
                    SettingsButton { required property var modelData; label: modelData.n; selected: ShellState.barOpacity === modelData.v; onClicked: ShellState.barOpacity = modelData.v }
                }
            }
            Text { text: I18n.t("Edge gap is for Floating and Islands; Background is for every style except See-through."); color: Theme.dim; font.family: Theme.font; font.pixelSize: 10 }
            Text { text: I18n.t("Super+B hides or shows the bar."); color: Theme.dim; font.family: Theme.font; font.pixelSize: 10 }

            Heading { text: I18n.t("Clock") }
            RowLayout {
                spacing: 8
                Text { Layout.preferredWidth: 130; elide: Text.ElideRight; text: I18n.t("Format"); color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                SettingsButton { label: I18n.t("24-hour (21:05)"); selected: !ShellState.clock12h; onClicked: ShellState.clock12h = false }
                SettingsButton { label: I18n.t("12-hour (9:05 PM)"); selected: ShellState.clock12h; onClicked: ShellState.clock12h = true }
            }
            RowLayout {
                spacing: 8
                Text { Layout.preferredWidth: 130; elide: Text.ElideRight; text: I18n.t("Seconds"); color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                SettingsButton { label: I18n.t("Hide"); selected: !ShellState.clockSeconds; onClicked: ShellState.clockSeconds = false }
                SettingsButton { label: I18n.t("Show in the bar"); selected: ShellState.clockSeconds; onClicked: ShellState.clockSeconds = true }
            }
            RowLayout {
                spacing: 8
                Text { Layout.preferredWidth: 130; elide: Text.ElideRight; text: I18n.t("Date"); color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                Repeater {
                    model: [{id: "full", n: I18n.t("Thu 10 Dec")}, {id: "short", n: "10/12"}, {id: "none", n: I18n.t("Off")}]
                    SettingsButton { required property var modelData; label: modelData.n; selected: ShellState.barDate === modelData.id; onClicked: ShellState.barDate = modelData.id }
                }
            }

            Heading { text: I18n.t("Text and corners") }
            RowLayout {
                spacing: 8
                Text { Layout.preferredWidth: 130; elide: Text.ElideRight; text: I18n.t("Font"); color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                Repeater {
                    model: ["Hack", "JetBrains Mono", "Fira Code", "Inter", "Noto Sans", "DejaVu Sans", "Cantarell"].filter(f => f === "Hack" || Qt.fontFamilies().includes(f))
                    SettingsButton { required property string modelData; label: modelData; selected: Theme.font === modelData; onClicked: ShellState.font = modelData === "Hack" ? "" : modelData }
                }
            }
            RowLayout {
                spacing: 8
                Text { Layout.preferredWidth: 130; elide: Text.ElideRight; text: I18n.t("Other font"); color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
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
                    label: I18n.t("Use")
                    enabled: Qt.fontFamilies().includes(fontName.text.trim())
                    onClicked: ShellState.font = fontName.text.trim()
                }
            }
            RowLayout {
                spacing: 8
                Text { Layout.preferredWidth: 130; elide: Text.ElideRight; text: I18n.t("Size"); color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                Repeater {
                    model: [10, 11, 12, 13, 14]
                    SettingsButton { required property int modelData; implicitWidth: 56; label: String(modelData); selected: ShellState.fontSize === modelData; onClicked: ShellState.fontSize = modelData }
                }
            }
            RowLayout {
                spacing: 8
                Text { Layout.preferredWidth: 130; elide: Text.ElideRight; text: I18n.t("Corners"); color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                Repeater {
                    model: [{r: 0, n: I18n.t("Sharp")}, {r: 0.5, n: I18n.t("Slight")}, {r: 1, n: I18n.t("Round")}, {r: 1.5, n: I18n.t("Rounder")}]
                    SettingsButton { required property var modelData; label: modelData.n; selected: ShellState.round === modelData.r; onClicked: ShellState.round = modelData.r }
                }
            }
            Text { text: I18n.t("For the shell: bar, panels, settings. Apps keep their own fonts."); color: Theme.dim; font.family: Theme.font; font.pixelSize: 10 }

            Heading { text: I18n.t("Windows") }
            Text {
                Layout.fillWidth: true; wrapMode: Text.Wrap
                text: I18n.t("Space between tiled windows and the border around them (Sway, River and Niri; driftwm windows float freely).")
                color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize
            }
            RowLayout {
                spacing: 8
                Text { Layout.preferredWidth: 130; elide: Text.ElideRight; text: I18n.t("Gaps"); color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                Repeater {
                    model: ["0", "4", "8", "12", "20"]
                    SettingsButton { required property string modelData; implicitWidth: 56; label: modelData; selected: page.look.gaps === modelData; onClicked: page.run(["nateli-look", "set", "gaps", modelData]) }
                }
            }
            RowLayout {
                spacing: 8
                Text { Layout.preferredWidth: 130; elide: Text.ElideRight; text: I18n.t("Border"); color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                Repeater {
                    model: ["0", "1", "2", "3", "5"]
                    SettingsButton { required property string modelData; implicitWidth: 56; label: modelData; selected: page.look.border === modelData; onClicked: page.run(["nateli-look", "set", "border", modelData]) }
                }
            }
            RowLayout {
                spacing: 8
                Text { Layout.preferredWidth: 130; elide: Text.ElideRight; text: I18n.t("Border color"); color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                Repeater {
                    model: [{id: "white", n: I18n.t("White")}, {id: "accent", n: I18n.t("Theme accent")}, {id: "dim", n: I18n.t("Soft")}]
                    SettingsButton { required property var modelData; label: modelData.n; selected: (page.look.bordercolor ?? "white") === modelData.id; onClicked: page.run(["nateli-look", "set", "bordercolor", modelData.id]) }
                }
            }
            RowLayout {
                spacing: 8
                Text { Layout.preferredWidth: 130; elide: Text.ElideRight; text: I18n.t("Other windows"); color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                Repeater {
                    model: [{id: "1", n: I18n.t("Solid")}, {id: "0.95", n: "95%"}, {id: "0.9", n: "90%"}, {id: "0.8", n: "80%"}]
                    SettingsButton { required property var modelData; label: modelData.n; selected: (page.look.opacity ?? "1") === modelData.id; onClicked: page.run(["nateli-look", "set", "opacity", modelData.id]) }
                }
            }
            Text { text: I18n.t("Windows without focus become see-through on Niri; the window you use and games stay solid."); color: Theme.dim; font.family: Theme.font; font.pixelSize: 10 }
            Heading { text: I18n.t("Icons and cursor") }
            RowLayout {
                spacing: 8
                Text { Layout.preferredWidth: 130; elide: Text.ElideRight; Layout.alignment: Qt.AlignTop; text: I18n.t("Icons"); color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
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
                Text { Layout.preferredWidth: 130; elide: Text.ElideRight; Layout.alignment: Qt.AlignTop; text: I18n.t("Cursor"); color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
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
                text: I18n.t("Install more with xbps (for example papirus-icon-theme). Some apps pick up a new theme after restarting them.")
                color: Theme.dim; font.family: Theme.font; font.pixelSize: 10
            }

            Heading { text: I18n.t("Fullscreen games") }
            RowLayout {
                spacing: 8
                Text { Layout.preferredWidth: 130; elide: Text.ElideRight; text: I18n.t("Tearing"); color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                Repeater {
                    model: [{id: "on", n: I18n.t("On")}, {id: "off", n: I18n.t("Off")}]
                    SettingsButton { required property var modelData; label: modelData.n; selected: page.look.tear === modelData.id; onClicked: page.run(["nateli-look", "set", "tear", modelData.id]) }
                }
            }
            Text {
                Layout.fillWidth: true; wrapMode: Text.Wrap
                text: I18n.t("Fullscreen games may tear for lower input lag; everything else stays tear-free. Sway only; other desktops handle fullscreen on their own.")
                color: Theme.dim; font.family: Theme.font; font.pixelSize: 10
            }

            Heading { text: I18n.t("Your setup") }
            RowLayout {
                spacing: 8
                SettingsButton { label: I18n.t("Save"); onClicked: page.run(["nateli-setup", "export"]) }
                SettingsButton { label: I18n.t("Load"); onClicked: page.run(["nateli-setup", "import"]) }
                SettingsButton { label: I18n.t("Undo load"); onClicked: page.run(["nateli-setup", "undo"]) }
            }
            Text {
                Layout.fillWidth: true; wrapMode: Text.Wrap
                text: I18n.t("Save puts your colors, wallpaper, bar, keys and these settings in nateli-setup.tar.gz in your home folder. Copy it to another Nateli, put it in the home folder there and press Load.")
                color: Theme.dim; font.family: Theme.font; font.pixelSize: 10
            }

            Text {
                Layout.topMargin: 6
                text: I18n.t("Colors are in Themes; clock, music and other desktop widgets in Toggles.")
                color: Theme.dim; font.family: Theme.font; font.pixelSize: 10
            }
        }
    }
}
