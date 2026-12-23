import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pipewire

// On-screen popup for volume, screen brightness and keyboard backlight.
// Watches only; the popup window itself exists only while it is shown.
Scope {
    id: osd
    readonly property bool x11: !Quickshell.env("WAYLAND_DISPLAY")
    property string icon: ""
    property real level: 0        // 0..1
    property bool shown: false
    property bool ready: false    // ignore the first readings at startup

    function show(newIcon, newLevel) {
        if (!ready) return
        icon = newIcon
        level = newLevel
        shown = true
        hideTimer.restart()
    }

    Timer { id: hideTimer; interval: 1500; onTriggered: osd.shown = false }
    Timer { interval: 2000; running: true; onTriggered: osd.ready = true }

    // Volume: Pipewire tells us about every change.
    readonly property var sink: Pipewire.defaultAudioSink
    PwObjectTracker { objects: [osd.sink] }
    Connections {
        target: osd.sink?.audio ?? null
        function onVolumeChanged() { osd.show(osd.sink.audio.muted ? "󰝟" : "󰕾", osd.sink.audio.volume) }
        function onMutedChanged() { osd.show(osd.sink.audio.muted ? "󰝟" : "󰕾", osd.sink.audio.muted ? 0 : osd.sink.audio.volume) }
    }

    // Screen brightness: first device in /sys/class/backlight (none on most desktops).
    property string backlight: ""
    Process {
        running: true
        command: ["ls", "/sys/class/backlight"]
        stdout: StdioCollector { onStreamFinished: osd.backlight = text.split("\n")[0].trim() }
    }
    FileView { id: blMax; path: osd.backlight ? "/sys/class/backlight/" + osd.backlight + "/max_brightness" : "" }
    FileView {
        path: osd.backlight ? "/sys/class/backlight/" + osd.backlight + "/brightness" : ""
        watchChanges: true
        onFileChanged: {
            reload()
            const max = parseInt(blMax.text()) || 1
            osd.show("󰃠", parseInt(text()) / max)
        }
    }

    // Keyboard backlight: any LED named *kbd_backlight* (e.g. asus::kbd_backlight).
    property string kbd: ""
    Process {
        running: true
        command: ["ls", "/sys/class/leds"]
        stdout: StdioCollector {
            onStreamFinished: osd.kbd = text.split("\n").find(l => l.includes("kbd_backlight")) ?? ""
        }
    }
    FileView { id: kbdMax; path: osd.kbd ? "/sys/class/leds/" + osd.kbd + "/max_brightness" : "" }
    FileView {
        id: kbdLevel
        path: osd.kbd ? "/sys/class/leds/" + osd.kbd + "/brightness" : ""
        property int last: -1
        onLoaded: {
            const v = parseInt(text())
            if (last >= 0 && v !== last) osd.show("󰌌", v / (parseInt(kbdMax.text()) || 1))
            last = v
        }
    }
    // shortcut: the keyboard light is changed by firmware hotkeys, which sysfs does not report to file watchers, so it is re-read once a second; upgrade if Quickshell gains a poll()-based watcher.
    Timer { interval: 1000; repeat: true; running: osd.kbd !== ""; onTriggered: kbdLevel.reload() }

    LazyLoader {
        active: osd.shown && !osd.x11
        PanelWindow {
            id: osdWin
            anchors.bottom: true
            margins.bottom: 80
            exclusionMode: ExclusionMode.Ignore
            // Wayland: above fullscreen windows (attached properties would fail to load on X11).
            Component.onCompleted: if (Quickshell.env("WAYLAND_DISPLAY")) osdWin.WlrLayershell.layer = WlrLayer.Overlay
            implicitWidth: 260
            implicitHeight: 48
            color: "transparent"
            mask: Region {}   // clicks go through

            OsdBox { anchors.fill: parent }
        }
    }
    // X11 (i3): a panel window would be a dock there and squeeze every window; a borderless
    // floating window instead, placed over the screen by the i3 config (title nateli-popup).
    LazyLoader {
        active: osd.shown && osd.x11
        FloatingWindow {
            title: "nateli-popup"
            implicitWidth: Quickshell.screens[0]?.width ?? 1280
            implicitHeight: Quickshell.screens[0]?.height ?? 800
            color: "transparent"
            mask: Region {}   // clicks go through
            OsdBox { width: 260; height: 48; anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 80 } }
        }
    }
    component OsdBox: Rectangle {
        radius: 10 * Theme.round
        color: Theme.bg
        border.color: Theme.border
        RowLayout {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 12
            Text { textFormat: Text.PlainText; text: osd.icon; color: Theme.fg; font.family: Theme.font; font.pixelSize: 18 }
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 6
                radius: 3 * Theme.round
                color: Theme.bgAlt
                Rectangle {
                    width: parent.width * Math.min(1, osd.level)
                    height: parent.height
                    radius: 3 * Theme.round
                    color: osd.level > 1 ? Theme.red : Theme.fg
                }
            }
            Text {
                textFormat: Text.PlainText
                text: Math.round(osd.level * 100) + "%"
                color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize
                Layout.preferredWidth: 40
                horizontalAlignment: Text.AlignRight
            }
        }
    }
}
