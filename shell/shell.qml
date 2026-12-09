//@ pragma UseQApplication
import QtQuick
import Quickshell
import Quickshell.Io

// Nateli shell: one bar per screen. Popups, the settings window and the
// first-boot welcome load only when opened (T28, T23).
ShellRoot {
    id: shellRoot
    property bool settingsOpen: false
    property bool welcomeShown: false
    property bool welcomeForced: false

    function toggleSettings(): void { settingsOpen = !settingsOpen }

    IpcHandler {
        target: "settings"
        function toggle(): void { shellRoot.toggleSettings() }
    }

    IpcHandler {
        target: "welcome"
        function show(): void { shellRoot.welcomeForced = true }
    }

    Loader {
        active: shellRoot.settingsOpen
        source: "SettingsWindow.qml"
        onLoaded: item.closing.connect(() => shellRoot.settingsOpen = false)
    }

    Loader {
        id: welcomeLoader
        active: shellRoot.welcomeShown || shellRoot.welcomeForced
        source: "Welcome.qml"
        onLoaded: item.closed.connect(() => {
            shellRoot.welcomeShown = false
            shellRoot.welcomeForced = false
        })
    }

    // The welcome file exists once it has been closed unticked; then nothing of it stays loaded.
    Process {
        id: welcomeCheck
        command: ["test", "-e", Quickshell.env("HOME") + "/.config/nateli/welcome-done"]
        running: true
        onExited: exitCode => { if (exitCode !== 0) shellRoot.welcomeShown = true }
    }

    Osd {}
    Notifications {}

    Variants {
        model: Quickshell.screens
        Bar { settingsToggle: () => shellRoot.toggleSettings() }
    }
}
