import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

// Wallpapers: Nateli's own, the user's pictures, slideshow and lock screen. All through nateli-look.
SettingsPage {
    id: page
    resetPage: "wallpaper"
    title: I18n.t("Wallpaper")
    property var look: ({})
    property var walls: []
    readonly property string picDir: Quickshell.env("HOME") + "/Pictures/Wallpapers"
    readonly property string sysDir: "/usr/share/backgrounds/nateli/"
    readonly property string current: look.wallpaper ?? ""
    readonly property bool matching: current === "" || current.startsWith(sysDir + "nateli-eclipse")
    readonly property var own: walls.filter(w => !w.startsWith(sysDir))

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
    Process {
        id: scan
        running: true
        command: ["sh", "-c", "mkdir -p \"$1\"; find /usr/share/backgrounds/nateli \"$1\" -maxdepth 1 -type f \\( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \\) 2>/dev/null | sort", "sh", page.picDir]
        stdout: StdioCollector { onStreamFinished: { const w = text.trim().split("\n").filter(x => x); if (w.join("\n") !== page.walls.join("\n")) page.walls = w } }
    }
    // Pictures added to the folder show up while the page is open.
    Timer { interval: 3000; repeat: true; running: page.visible; onTriggered: scan.running = true }
    onMessageChanged: if (message === "") read.running = true

    component Heading: Text { textFormat: Text.PlainText; Layout.topMargin: 10; color: Theme.fg; font.family: Theme.font; font.pixelSize: 15 }
    component Dim: Text { textFormat: Text.PlainText; Layout.fillWidth: true; wrapMode: Text.Wrap; color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
    component RowName: Text { textFormat: Text.PlainText; Layout.preferredWidth: 130; elide: Text.ElideRight; color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
    component Grid: Flow {
        id: grid
        property var files: []
        Layout.fillWidth: true
        spacing: 10
        Repeater {
            model: grid.files
            Rectangle {
                id: pic
                required property string modelData
                readonly property bool current: page.current === modelData
                width: 176; height: 99; radius: 10 * Theme.round
                color: Theme.bgAlt
                border.width: current ? 3 : 1
                border.color: current || hover.containsMouse ? Theme.accent : Theme.border
                clip: true
                Image {
                    anchors { fill: parent; margins: parent.border.width }
                    source: "file://" + pic.modelData.split("/").map(encodeURIComponent).join("/")
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    sourceSize.width: 352; sourceSize.height: 198
                }
                MouseArea { id: hover; anchors.fill: parent; hoverEnabled: true; onClicked: page.run(["nateli-look", "set", "wallpaper", pic.modelData]) }
            }
        }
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

            RowLayout {
                spacing: 8
                SettingsButton {
                    label: I18n.t("Match the theme"); selected: page.matching
                    onClicked: page.run(["sh", "-c", 'nateli-look themewall "$(nateli-theme current)" force'])
                }
                SettingsButton {
                    label: I18n.t("Colors from this wallpaper")
                    enabled: page.current !== ""
                    // matugen is optional: a terminal installs it the first time
                    onClicked: Quickshell.execDetached(["sh", "-c",
                        'if command -v matugen >/dev/null; then nateli-theme wallpaper "$1"; else nateli-terminal -e sh -c \'sudo xbps-install -Syu xbps && sudo xbps-install -yu matugen && nateli-theme wallpaper "$1"; echo; read -p "Press Enter to close" x\' sh "$1"; fi',
                        "sh", page.current])
                }
            }
            Dim { text: page.matching ? I18n.t("The wallpaper changes with your theme. Pick another picture to keep that one.") : I18n.t("Your picture stays when you change themes.") }

            Heading { text: I18n.t("Your pictures") }
            Grid { files: page.own; visible: page.own.length > 0 }
            Dim { text: I18n.t("Put your own pictures in ") + page.picDir + I18n.t(" to see them here.") }
            SettingsButton { label: I18n.t("Open the folder"); onClicked: Quickshell.execDetached(["xdg-open", page.picDir]) }

            Heading { text: I18n.t("From Nateli") }
            Grid { files: page.walls.filter(w => w.startsWith(page.sysDir)) }

            Heading { text: I18n.t("Slideshow and lock screen") }
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                RowName { text: I18n.t("Slideshow") }
                Flow {
                    Layout.fillWidth: true
                    spacing: 8
                    Repeater {
                        model: [{id: "off", n: I18n.t("Off")}, {id: "10", n: I18n.t("10 min")}, {id: "30", n: I18n.t("30 min")}, {id: "60", n: I18n.t("1 hour")}]
                        SettingsButton { required property var modelData; label: modelData.n; selected: (page.look.slideshow ?? "off") === modelData.id; onClicked: page.run(["nateli-look", "set", "slideshow", modelData.id]) }
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                RowName { text: I18n.t("Lock screen") }
                Flow {
                    Layout.fillWidth: true
                    spacing: 8
                    Repeater {
                        model: [{id: "black", n: I18n.t("Black")}, {id: "wallpaper", n: I18n.t("Wallpaper")}]
                        SettingsButton { required property var modelData; label: modelData.n; selected: (page.look.lock ?? "black") === modelData.id; onClicked: page.run(["nateli-look", "set", "lock", modelData.id]) }
                    }
                }
            }
        }
    }
}
