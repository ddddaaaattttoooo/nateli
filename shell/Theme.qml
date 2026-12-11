pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Colors from ~/.config/nateli/shell-colors.json (written by nateli-theme); Nateli Mono until then.
Singleton {
    readonly property color bg: colors.bg
    readonly property color bgAlt: colors.bgAlt
    readonly property color fg: colors.fg
    readonly property color dim: colors.dim
    readonly property color border: colors.border
    readonly property color accent: colors.accent
    readonly property color red: colors.red
    // ნათელი when the system language is Georgian (LANG=ka_GE...), otherwise Nateli Linux.
    readonly property string productName: (Quickshell.env("LANG") || "").startsWith("ka") ? "ნათელი" : "Nateli Linux"
    // Settings > Look: font, size and corner roundness (radius values are multiplied by `round`).
    readonly property string font: ShellState.font || "Hack"
    readonly property int fontSize: ShellState.fontSize
    readonly property real round: ShellState.round

    FileView {
        path: Quickshell.env("HOME") + "/.config/nateli/shell-colors.json"
        watchChanges: true
        onFileChanged: reload()
        JsonAdapter {
            id: colors
            property string bg: "#000000"
            property string bgAlt: "#1a1a1a"
            property string fg: "#ffffff"
            property string dim: "#555555"
            property string border: "#333333"
            property string accent: "#ffffff"
            property string red: "#ff5555"
        }
    }
}
