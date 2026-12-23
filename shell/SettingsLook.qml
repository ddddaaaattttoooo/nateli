import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

// Ricing on the window managers: wallpaper, bar, gaps and borders.
// wallpaper, gaps and borders go through nateli-look; the bar is the shell's own.
SettingsPage {
    id: page
    // desktop environments only get wallpaper, icons and cursor here
    readonly property bool shell: Desktop.wm
    resetPage: "look"
    title: I18n.t("Look")
    property var look: ({wallpaper: "", gaps: "4", outergaps: "0", border: "1"})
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
    readonly property var configFiles: ({sway: "sway/config", river: "river/init", niri: "niri/config.kdl", i3: "i3/config", driftwm: "driftwm/config.toml"})
    readonly property string configPath: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/" + (configFiles[Desktop.name] || "")
    readonly property string skelPath: "/etc/skel/.config/" + (configFiles[Desktop.name] || "")
    property bool resetAsk: false
    Process {
        id: resetConfig
        command: ["sh", "-c", 'f=$2; if [ -f "$f" ]; then cp "$f" "$f.bak-$(date +%Y%m%d-%H%M%S)"; fi; mkdir -p "${f%/*}"; cp "$1" "$f"', "sh", page.skelPath, page.configPath]
        onExited: page.resetAsk = false
    }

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
    // Nateli's wallpapers plus the user's own
    Process {
        id: scan
        running: true
        command: ["sh", "-c", "mkdir -p \"$1\"; find /usr/share/backgrounds/nateli \"$1\" -maxdepth 1 -type f \\( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \\) 2>/dev/null | sort", "sh", page.picDir]
        stdout: StdioCollector { onStreamFinished: page.walls = text.trim().split("\n").filter(x => x) }
    }
    // installed icon and cursor themes
    property var iconThemes: []
    property var cursorThemes: []
    Process { running: true; command: ["nateli-look", "list", "icons"]; stdout: StdioCollector { onStreamFinished: page.iconThemes = text.trim().split("\n").filter(x => x) } }
    Process { running: true; command: ["nateli-look", "list", "cursors"]; stdout: StdioCollector { onStreamFinished: page.cursorThemes = text.trim().split("\n").filter(x => x) } }
    onMessageChanged: if (message === "") read.running = true

    component Heading: Text { textFormat: Text.PlainText; Layout.topMargin: 10; color: Theme.fg; font.family: Theme.font; font.pixelSize: 15 }
    component GapSlider: RowLayout {
        id: gapSlider
        property string label
        property string key
        property int max: 40
        property int shown: parseInt(page.look[key] ?? "0")
        property int drag: -1
        signal chosen(int v)
        spacing: 8
        Text { textFormat: Text.PlainText; Layout.preferredWidth: 130; elide: Text.ElideRight; text: gapSlider.label; color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
        Rectangle {
            id: gapTrack
            Layout.fillWidth: true
            implicitHeight: 10
            radius: 5 * Theme.round
            color: Theme.bgAlt
            Rectangle {
                width: Math.max(10, gapTrack.width * (gapSlider.drag >= 0 ? gapSlider.drag : gapSlider.shown) / gapSlider.max)
                height: parent.height; radius: 5 * Theme.round; color: Theme.accent
            }
            MouseArea {
                anchors { fill: parent; topMargin: -8; bottomMargin: -8 }
                function at(x) { return Math.max(0, Math.min(gapSlider.max, Math.round(x / gapTrack.width * gapSlider.max))) }
                onPressed: m => gapSlider.drag = at(m.x)
                onPositionChanged: m => { if (pressed) gapSlider.drag = at(m.x) }
                onReleased: { if (gapSlider.drag >= 0) gapSlider.chosen(gapSlider.drag); gapSlider.drag = -1 }
                onWheel: w => gapSlider.chosen(Math.max(0, Math.min(gapSlider.max, gapSlider.shown + (w.angleDelta.y > 0 ? 1 : -1))))
            }
        }
        Text { textFormat: Text.PlainText; text: String(gapSlider.drag >= 0 ? gapSlider.drag : gapSlider.shown); font.family: Theme.font; font.pixelSize: 11; color: Theme.dim; Layout.preferredWidth: 32; horizontalAlignment: Text.AlignRight }
    }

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

            Heading { visible: page.shell; Layout.topMargin: 0; text: I18n.t("Ready-made looks") }
            Flow {
                visible: page.shell
                Layout.fillWidth: true; spacing: 8
                Repeater {
                    model: [{id: "minimal", n: I18n.t("Minimal")}, {id: "islands", n: I18n.t("Floating islands")}, {id: "glass", n: I18n.t("Glass")}, {id: "classic", n: I18n.t("Classic")}, {id: "vertical", n: I18n.t("Vertical")}]
                    SettingsButton { required property var modelData; label: modelData.n; onClicked: page.run(["nateli-setup", "look", modelData.id]) }
                }
                SettingsButton { label: I18n.t("Undo"); onClicked: page.run(["nateli-setup", "undo"]) }
            }
            Text {
                textFormat: Text.PlainText
                visible: page.shell
                Layout.fillWidth: true; wrapMode: Text.Wrap
                text: I18n.t("Changes the bar, corners, gaps and colors at once. Your own wallpaper and keys stay.")
                color: Theme.dim; font.family: Theme.font; font.pixelSize: 10
            }

            // shared looks from GitHub; loaded only when asked, uses the internet
            Heading { visible: page.shell; text: I18n.t("Shared looks") }
            Flow {
                visible: page.shell
                Layout.fillWidth: true; spacing: 8
                SettingsButton { visible: page.gallery.length === 0; label: galleryList.running ? I18n.t("Loading…") : I18n.t("Show shared looks"); onClicked: galleryList.running = true }
                Repeater {
                    model: page.gallery
                    SettingsButton { required property string modelData; label: modelData; onClicked: page.run(["nateli-look", "install", modelData]) }
                }
            }
            Text {
                textFormat: Text.PlainText
                visible: page.shell
                Layout.fillWidth: true; wrapMode: Text.Wrap
                text: page.galleryError || I18n.t("Full setups people shared: wallpaper, bar, colors and keys. Undo goes back.")
                color: Theme.dim; font.family: Theme.font; font.pixelSize: 10
            }

            Heading { text: I18n.t("Wallpaper") }
            Text {
                textFormat: Text.PlainText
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
                    // matugen is optional: a terminal installs it the first time
                    onClicked: Quickshell.execDetached(["sh", "-c",
                        'if command -v matugen >/dev/null; then nateli-theme wallpaper "$1"; else nateli-terminal -e sh -c \'sudo xbps-install -Syu xbps && sudo xbps-install -yu matugen && nateli-theme wallpaper "$1"; echo; read -p "Press Enter to close" x\' sh "$1"; fi',
                        "sh", page.look.wallpaper])
                }
                Text { textFormat: Text.PlainText; text: I18n.t("Makes a theme from it (back to any other in Themes)."); color: Theme.dim; font.family: Theme.font; font.pixelSize: 10 }
            }
            RowLayout {
                spacing: 8
                Text { textFormat: Text.PlainText; Layout.preferredWidth: 130; elide: Text.ElideRight; text: I18n.t("Slideshow"); color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                Repeater {
                    model: [{id: "off", n: I18n.t("Off")}, {id: "10", n: I18n.t("10 min")}, {id: "30", n: I18n.t("30 min")}, {id: "60", n: I18n.t("1 hour")}]
                    SettingsButton { required property var modelData; label: modelData.n; selected: (page.look.slideshow ?? "off") === modelData.id; onClicked: page.run(["nateli-look", "set", "slideshow", modelData.id]) }
                }
            }
            RowLayout {
                spacing: 8
                Text { textFormat: Text.PlainText; Layout.preferredWidth: 130; elide: Text.ElideRight; text: I18n.t("Lock screen"); color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                Repeater {
                    model: [{id: "black", n: I18n.t("Black")}, {id: "wallpaper", n: I18n.t("Wallpaper")}]
                    SettingsButton { required property var modelData; label: modelData.n; selected: (page.look.lock ?? "black") === modelData.id; onClicked: page.run(["nateli-look", "set", "lock", modelData.id]) }
                }
            }

            Heading { visible: page.shell; text: I18n.t("Bar") }
            Text { textFormat: Text.PlainText; visible: page.shell; text: I18n.t("Position, style and items are in Settings > Bar and dock."); color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }


            Heading { visible: page.shell; text: I18n.t("Clock") }
            RowLayout {
                visible: page.shell
                spacing: 8
                Text { textFormat: Text.PlainText; Layout.preferredWidth: 130; elide: Text.ElideRight; text: I18n.t("Format"); color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                SettingsButton { label: I18n.t("24-hour (21:05)"); selected: !ShellState.clock12h; onClicked: ShellState.clock12h = false }
                SettingsButton { label: I18n.t("12-hour (9:05 PM)"); selected: ShellState.clock12h; onClicked: ShellState.clock12h = true }
            }
            RowLayout {
                visible: page.shell
                spacing: 8
                Text { textFormat: Text.PlainText; Layout.preferredWidth: 130; elide: Text.ElideRight; text: I18n.t("Seconds"); color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                SettingsButton { label: I18n.t("Hide"); selected: !ShellState.clockSeconds; onClicked: ShellState.clockSeconds = false }
                SettingsButton { label: I18n.t("Show in the bar"); selected: ShellState.clockSeconds; onClicked: ShellState.clockSeconds = true }
            }
            RowLayout {
                visible: page.shell
                spacing: 8
                Text { textFormat: Text.PlainText; Layout.preferredWidth: 130; elide: Text.ElideRight; text: I18n.t("Date"); color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                Repeater {
                    model: [{id: "full", n: I18n.t("Thu 10 Dec")}, {id: "short", n: "10/12"}, {id: "none", n: I18n.t("Off")}]
                    SettingsButton { required property var modelData; label: modelData.n; selected: ShellState.barDate === modelData.id; onClicked: ShellState.barDate = modelData.id }
                }
            }

            Heading { visible: page.shell; text: I18n.t("Text and corners") }
            RowLayout {
                visible: page.shell
                spacing: 8
                Text { textFormat: Text.PlainText; Layout.preferredWidth: 130; elide: Text.ElideRight; text: I18n.t("Font"); color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                Repeater {
                    model: ["Hack", "JetBrains Mono", "Fira Code", "Inter", "Noto Sans", "DejaVu Sans", "Cantarell"].filter(f => f === "Hack" || Qt.fontFamilies().includes(f))
                    SettingsButton { required property string modelData; label: modelData; selected: Theme.font === modelData; onClicked: ShellState.font = modelData === "Hack" ? "" : modelData }
                }
            }
            RowLayout {
                visible: page.shell
                spacing: 8
                Text { textFormat: Text.PlainText; Layout.preferredWidth: 130; elide: Text.ElideRight; text: I18n.t("Other font"); color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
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
                visible: page.shell
                spacing: 8
                Text { textFormat: Text.PlainText; Layout.preferredWidth: 130; elide: Text.ElideRight; text: I18n.t("Size"); color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                Repeater {
                    model: [10, 11, 12, 13, 14]
                    SettingsButton { required property int modelData; implicitWidth: 56; label: String(modelData); selected: ShellState.fontSize === modelData; onClicked: ShellState.fontSize = modelData }
                }
            }
            RowLayout {
                visible: page.shell
                spacing: 8
                Text { textFormat: Text.PlainText; Layout.preferredWidth: 130; elide: Text.ElideRight; text: I18n.t("Corners"); color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                Repeater {
                    model: [{r: 0, n: I18n.t("Sharp")}, {r: 0.5, n: I18n.t("Slight")}, {r: 1, n: I18n.t("Round")}, {r: 1.5, n: I18n.t("Rounder")}]
                    SettingsButton { required property var modelData; label: modelData.n; selected: ShellState.round === modelData.r; onClicked: ShellState.round = modelData.r }
                }
            }
            Text { textFormat: Text.PlainText; visible: page.shell; text: I18n.t("For the shell: bar, panels, settings. Apps keep their own fonts."); color: Theme.dim; font.family: Theme.font; font.pixelSize: 10 }

            Heading { visible: page.shell && (Desktop.can("gaps") || Desktop.can("border") || Desktop.can("opacity")); text: I18n.t("Windows") }
            Text {
                textFormat: Text.PlainText
                visible: page.shell && (Desktop.can("gaps"))
                Layout.fillWidth: true; wrapMode: Text.Wrap
                text: I18n.t("Space between tiled windows and the border around them (Sway, River and Niri; driftwm windows float freely).")
                color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize
            }
            RowLayout {
                visible: page.shell && (Desktop.can("gaps"))
                spacing: 8
                Text { textFormat: Text.PlainText; Layout.preferredWidth: 130; elide: Text.ElideRight; text: I18n.t("Gaps"); color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                Repeater {
                    model: ["0", "4", "8", "12", "20"]
                    SettingsButton { required property string modelData; implicitWidth: 56; label: modelData; selected: page.look.gaps === modelData; onClicked: page.run(["nateli-look", "set", "gaps", modelData]) }
                }
            }
            RowLayout {
                visible: page.shell && (Desktop.can("border"))
                spacing: 8
                Text { textFormat: Text.PlainText; Layout.preferredWidth: 130; elide: Text.ElideRight; text: I18n.t("Border"); color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                Repeater {
                    model: ["0", "1", "2", "3", "5"]
                    SettingsButton { required property string modelData; implicitWidth: 56; label: modelData; selected: page.look.border === modelData; onClicked: page.run(["nateli-look", "set", "border", modelData]) }
                }
            }
            RowLayout {
                visible: page.shell && (Desktop.can("bordercolor"))
                spacing: 8
                Text { textFormat: Text.PlainText; Layout.preferredWidth: 130; elide: Text.ElideRight; text: I18n.t("Border color"); color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                Repeater {
                    model: [{id: "white", n: I18n.t("White")}, {id: "accent", n: I18n.t("Theme accent")}, {id: "dim", n: I18n.t("Soft")}]
                    SettingsButton { required property var modelData; label: modelData.n; selected: (page.look.bordercolor ?? "white") === modelData.id; onClicked: page.run(["nateli-look", "set", "bordercolor", modelData.id]) }
                }
            }
            RowLayout {
                visible: page.shell && (Desktop.can("opacity"))
                spacing: 8
                Text { textFormat: Text.PlainText; Layout.preferredWidth: 130; elide: Text.ElideRight; text: I18n.t("Other windows"); color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                Repeater {
                    model: [{id: "1", n: I18n.t("Solid")}, {id: "0.95", n: "95%"}, {id: "0.9", n: "90%"}, {id: "0.8", n: "80%"}]
                    SettingsButton { required property var modelData; label: modelData.n; selected: (page.look.opacity ?? "1") === modelData.id; onClicked: page.run(["nateli-look", "set", "opacity", modelData.id]) }
                }
            }
            Text { textFormat: Text.PlainText; visible: page.shell && (Desktop.can("opacity")); text: I18n.t("Windows without focus become see-through on Niri; the window you use and games stay solid."); color: Theme.dim; font.family: Theme.font; font.pixelSize: 10 }
            Heading { text: I18n.t("Icons and cursor") }
            RowLayout {
                spacing: 8
                Text { textFormat: Text.PlainText; Layout.preferredWidth: 130; elide: Text.ElideRight; Layout.alignment: Qt.AlignTop; text: I18n.t("Icons"); color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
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
                Text { textFormat: Text.PlainText; Layout.preferredWidth: 130; elide: Text.ElideRight; Layout.alignment: Qt.AlignTop; text: I18n.t("Cursor"); color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                Flow {
                    Layout.fillWidth: true; spacing: 8
                    Repeater {
                        model: page.cursorThemes
                        SettingsButton { required property string modelData; label: modelData; selected: page.look.cursor === modelData; onClicked: page.run(["nateli-look", "set", "cursor", modelData]) }
                    }
                }
            }
            Text {
                textFormat: Text.PlainText
                Layout.fillWidth: true; wrapMode: Text.Wrap
                text: I18n.t("Install more with xbps (for example papirus-icon-theme). Some apps pick up a new theme after restarting them.")
                color: Theme.dim; font.family: Theme.font; font.pixelSize: 10
            }

            Heading { visible: page.shell && (Desktop.can("tear")); text: I18n.t("Fullscreen games") }
            RowLayout {
                visible: page.shell && (Desktop.can("tear"))
                spacing: 8
                Text { textFormat: Text.PlainText; Layout.preferredWidth: 130; elide: Text.ElideRight; text: I18n.t("Tearing"); color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                Repeater {
                    model: [{id: "on", n: I18n.t("On")}, {id: "off", n: I18n.t("Off")}]
                    SettingsButton { required property var modelData; label: modelData.n; selected: page.look.tear === modelData.id; onClicked: page.run(["nateli-look", "set", "tear", modelData.id]) }
                }
            }
            Text {
                textFormat: Text.PlainText
                visible: page.shell && (Desktop.can("tear"))
                Layout.fillWidth: true; wrapMode: Text.Wrap
                text: I18n.t("Fullscreen games may tear for lower input lag; everything else stays tear-free. Sway only; other desktops handle fullscreen on their own.")
                color: Theme.dim; font.family: Theme.font; font.pixelSize: 10
            }

            Heading { visible: !ShellState.settingsSimple && Desktop.wm; text: I18n.t("Advanced") }
            RowLayout {
                visible: !ShellState.settingsSimple && Desktop.wm
                spacing: 8
                SettingsButton {
                    label: I18n.t("Edit config")
                    onClicked: Quickshell.execDetached(["nateli-terminal", "-e", "nano", page.configPath])
                }
                SettingsButton {
                    visible: (Desktop.name === "sway" || Desktop.name === "i3") && !page.resetAsk   // Niri and driftwm reload by themselves; River would start everything twice
                    label: I18n.t("Reload")
                    onClicked: {
                        if (Desktop.name === "sway") Quickshell.execDetached(["swaymsg", "reload"])
                        else if (Desktop.name === "i3") Quickshell.execDetached(["i3-msg", "reload"])
                    }
                }
                SettingsButton {
                    visible: !page.resetAsk
                    label: I18n.t("Reset config")
                    onClicked: page.resetAsk = true
                }
                SettingsButton {
                    visible: page.resetAsk
                    label: I18n.t("Yes")
                    selected: true
                    onClicked: resetConfig.running = true
                }
                SettingsButton {
                    visible: page.resetAsk
                    label: I18n.t("No")
                    onClicked: page.resetAsk = false
                }
            }
            Text {
                textFormat: Text.PlainText
                visible: !ShellState.settingsSimple && Desktop.wm && page.resetAsk
                Layout.fillWidth: true; wrapMode: Text.Wrap
                text: I18n.t("Reset config to the Nateli default? Your current file is backed up.")
                color: Theme.dim; font.family: Theme.font; font.pixelSize: 10
            }
            Text {
                textFormat: Text.PlainText
                visible: !ShellState.settingsSimple && Desktop.wm
                Layout.fillWidth: true; wrapMode: Text.Wrap
                text: I18n.t("Changes are kept; Reset brings the Nateli default back.")
                color: Theme.dim; font.family: Theme.font; font.pixelSize: 10
            }
            GapSlider {
                visible: !ShellState.settingsSimple && Desktop.can("outergaps")
                label: I18n.t("Inner gaps"); key: "gaps"
                onChosen: v => page.run(["nateli-look", "set", "gaps", String(v)])
            }
            GapSlider {
                visible: !ShellState.settingsSimple && Desktop.can("outergaps")
                label: I18n.t("Outer gaps"); key: "outergaps"
                onChosen: v => page.run(["nateli-look", "set", "outergaps", String(v)])
            }

            Heading { visible: page.shell; text: I18n.t("Your setup") }
            RowLayout {
                visible: page.shell
                spacing: 8
                SettingsButton { label: I18n.t("Save"); onClicked: page.run(["nateli-setup", "export"]) }
                SettingsButton { label: I18n.t("Load"); onClicked: page.run(["nateli-setup", "import"]) }
                SettingsButton { label: I18n.t("Undo load"); onClicked: page.run(["nateli-setup", "undo"]) }
            }
            Text {
                textFormat: Text.PlainText
                visible: page.shell
                Layout.fillWidth: true; wrapMode: Text.Wrap
                text: I18n.t("Save puts your colors, wallpaper, bar, keys and these settings in nateli-setup.tar.gz in your home folder. Copy it to another Nateli, put it in the home folder there and press Load.")
                color: Theme.dim; font.family: Theme.font; font.pixelSize: 10
            }

            Text {
                textFormat: Text.PlainText
                visible: page.shell
                Layout.topMargin: 6
                text: I18n.t("Colors are in Themes; clock, music and other desktop widgets in Toggles.")
                color: Theme.dim; font.family: Theme.font; font.pixelSize: 10
            }
        }
    }
}
