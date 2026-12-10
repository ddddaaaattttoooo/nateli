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
        target: "dashboard"
        function toggle(): void { ShellState.toggleDashboard() }
    }

    IpcHandler {
        target: "bar"
        function toggle(): void { ShellState.barHidden = !ShellState.barHidden }
    }

    IpcHandler {
        target: "controlcenter"
        function toggle(): void { ShellState.toggleControl() }
    }

    Connections {
        target: ShellState
        function onOpenSettings(): void { shellRoot.settingsOpen = true }
    }

    // Pop-out panels: loaded only while open (no RAM/CPU when closed).
    LazyLoader { active: ShellState.dashboardOpen; Dashboard {} }
    LazyLoader { active: ShellState.controlOpen; ControlCenter {} }

    IpcHandler {
        target: "welcome"
        function show(): void { shellRoot.welcomeForced = true }
    }

    // A window needs LazyLoader: a plain Loader never showed it (Extras/Settings did nothing).
    LazyLoader {
        active: shellRoot.settingsOpen
        SettingsWindow { onClosing: shellRoot.settingsOpen = false }
    }

    Loader {
        id: welcomeLoader
        active: shellRoot.welcomeShown || shellRoot.welcomeForced
        source: "Welcome.qml"
        onLoaded: item.done.connect(() => {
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

    DesktopWidgets {}
    Osd {}
    Notifications {}

    Variants {
        model: Quickshell.screens
        Bar {}
    }
}
