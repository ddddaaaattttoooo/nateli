pragma Singleton
import QtQuick
import Quickshell

// Friendly names for keybind actions and keys: Settings > Keybinds and the cheat sheet.
Singleton {
    function label(a) {
        const names = {
            "terminal": "Terminal", "files": "Files", "launcher": "App launcher", "overview": "Window overview", "overview-back": "Window overview, backwards", "settings": "Settings", "dashboard": "Dashboard",
            "control-center": "Control center", "toggle-bar": "Show or hide the bar", "clipboard": "Clipboard history",
            "lock": "Lock screen", "power-menu": "Power menu", "wifi-menu": "Wi-Fi menu", "bluetooth-menu": "Bluetooth menu",
            "nightlight": "Night light", "close": "Close window", "fullscreen": "Fullscreen", "float": "Float window",
            "quit": "Log out", "scratchpad": "Show scratchpad", "to-scratchpad": "Send window to scratchpad",
            "volume-up": "Volume up", "volume-down": "Volume down", "volume-mute": "Mute",
            "brightness-up": "Brightness up", "brightness-down": "Brightness down",
            "screenshot-area": "Screenshot of an area", "screenshot-screen": "Screenshot of the screen",
            "cheatsheet": "Show this cheat sheet"
        }
        if (names[a]) return I18n.t(names[a])
        let m = a.match(/^move-to-workspace-(\d)$/); if (m) return I18n.t("Move window to workspace ") + m[1]
        m = a.match(/^workspace-(\d)$/); if (m) return I18n.t("Workspace ") + m[1]
        m = a.match(/^focus-(\w+)$/); if (m) return I18n.t("Focus ") + I18n.t(m[1])
        m = a.match(/^move-(\w+)$/); if (m) return I18n.t("Move window ") + I18n.t(m[1])
        return a
    }
    function group(a) {
        if (/workspace/.test(a)) return "Workspaces"
        if (/^(close|fullscreen|float|quit|overview|focus-|move-|scratchpad|to-scratchpad)/.test(a)) return "Windows"
        if (/^(volume|brightness|screenshot)/.test(a)) return "Media and screenshots"
        return "Apps and shell"
    }
    readonly property var groups: ["Apps and shell", "Windows", "Workspaces", "Media and screenshots"]
    function chipName(p) {
        const n = { "super": I18n.t("Super"), "shift": I18n.t("Shift"), "ctrl": I18n.t("Ctrl"), "alt": I18n.t("Alt"), "return": I18n.t("Enter"), "space": I18n.t("Space"),
                    "escape": "Esc", "backspace": "Backspace", "delete": "Del", "comma": ",", "period": ".", "slash": "/", "print": "Print",
                    "left": "←", "right": "→", "up": "↑", "down": "↓", "tab": "Tab",
                    "xf86audioraisevolume": "Vol +", "xf86audiolowervolume": "Vol −", "xf86audiomute": "Mute",
                    "xf86monbrightnessup": "Bright +", "xf86monbrightnessdown": "Bright −" }
        return n[p] || p.toUpperCase()
    }
}
