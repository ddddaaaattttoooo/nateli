//@ pragma UseQApplication
import QtQuick
import Quickshell
import Quickshell.Io

// Nateli shell: one bar per screen. Popups and the settings window load only when opened (T28).
ShellRoot {
    id: shellRoot
    property bool settingsOpen: false

    function toggleSettings(): void { settingsOpen = !settingsOpen }

    IpcHandler {
        target: "settings"
        function toggle(): void { shellRoot.toggleSettings() }
    }

    Loader {
        active: shellRoot.settingsOpen
        source: "SettingsWindow.qml"
        onLoaded: item.closing.connect(() => shellRoot.settingsOpen = false)
    }

    Variants {
        model: Quickshell.screens
        Bar { settingsToggle: () => shellRoot.toggleSettings() }
    }
}
