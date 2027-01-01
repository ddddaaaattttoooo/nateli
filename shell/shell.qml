//@ pragma UseQApplication
import QtQuick
import Quickshell
import Quickshell.Io

// Nateli shell: one bar per screen. Popups, the settings window and the
// first-boot welcome load only when opened (T28, T23).
ShellRoot {
    id: shellRoot
    settings.watchFiles: false   // an update replaces the files one by one: reloading halfway showed an error. New version: after logging in again
    property bool settingsOpen: false
    property bool welcomeShown: false
    property bool welcomeForced: false
    property bool cheatOpen: false
    property bool cheatFirst: false   // first login: opens by itself once the welcome is closed
    // However it is closed (button, Esc, Super+/), the first time is then over.
    onCheatOpenChanged: if (!cheatOpen && cheatFirst) { cheatFirst = false; cheatSeen.running = true }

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
        target: "cheatsheet"
        function toggle(): void { shellRoot.cheatOpen = !shellRoot.cheatOpen }
    }

    IpcHandler {
        target: "controlcenter"
        function toggle(): void { ShellState.toggleControl() }
        function wifi(): void { ShellState.openControl("wifi") }
        function bluetooth(): void { ShellState.openControl("bt") }
    }

    // Super+Tab and Alt+Tab: open windows, each press one further.
    IpcHandler {
        id: overviewKeys
        target: "overview"
        function move(by: int): void {
            if (!ShellState.overviewOpen) { ShellState.closeAll(); ShellState.overviewSteps = 0; ShellState.overviewOpen = true }
            ShellState.overviewSteps += by
        }
        function next(): void { move(1) }
        function prev(): void { move(-1) }
    }
    // The keys come in here (nateli-switch).
    Process {
        running: true
        command: ["sh", "-c", 'p=$XDG_RUNTIME_DIR/nateli-switch; [ -p "$p" ] || { rm -f "$p"; mkfifo -m 600 "$p"; } && exec cat <>"$p"']
        stdout: SplitParser { onRead: way => overviewKeys.move(way === "prev" ? -1 : 1) }
    }

    Connections {
        target: ShellState
        function onOpenSettings(): void { shellRoot.settingsOpen = true }
    }

    // Pop-out panels: loaded only while open (no RAM/CPU when closed).
    LazyLoader { active: ShellState.dashboardOpen; Dashboard {} }
    LazyLoader { active: ShellState.controlOpen; ControlCenter {} }
    LazyLoader { active: ShellState.overviewOpen; Overview {} }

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
            if (shellRoot.cheatFirst) shellRoot.cheatOpen = true
        })
    }

    // The welcome file exists once it has been closed unticked; then nothing of it stays loaded.
    Process {
        id: welcomeCheck
        command: ["test", "-e", Quickshell.env("HOME") + "/.config/nateli/welcome-done"]
        running: true
        onExited: exitCode => { if (exitCode !== 0) shellRoot.welcomeShown = true; cheatCheck.running = true }
    }

    // Cheat sheet: ~/.config/nateli/cheatsheet-seen is written the first time it is closed.
    readonly property string cheatSeenFile: Quickshell.env("HOME") + "/.config/nateli/cheatsheet-seen"
    // Runs after the welcome check, so the two never open together.
    Process {
        id: cheatCheck
        command: ["test", "-e", shellRoot.cheatSeenFile]
        onExited: exitCode => {
            shellRoot.cheatFirst = exitCode !== 0
            if (shellRoot.cheatFirst && !welcomeLoader.active) shellRoot.cheatOpen = true
        }
    }
    Process { id: cheatSeen; command: ["sh", "-c", 'mkdir -p "${1%/*}" && touch "$1"', "sh", shellRoot.cheatSeenFile] }
    LazyLoader {
        active: shellRoot.cheatOpen
        Cheatsheet {
            firstTime: shellRoot.cheatFirst
            onDone: shellRoot.cheatOpen = false
        }
    }

    // Wayland only: on X11 (i3) these windows would be docks that squeeze every other window.
    LazyLoader { active: !!Quickshell.env("WAYLAND_DISPLAY"); DesktopWidgets {} }
    Osd {}
    Notifications {}

    Variants {
        // Settings > Bar and dock can leave screens without a bar.
        // New entries when the bar moves between a side and top/bottom: the bar is built again, since
        // its layouts kept side positions and hid the right-hand items after a move back.
        model: Quickshell.screens.filter(s => !ShellState.barOffScreens.includes(s.name)).map(s => ({ screen: s, vertical: ShellState.barVertical }))
        Bar {}
    }
    // Dock: off until switched on in Settings > Bar and dock.
    LazyLoader { active: ShellState.dock; Dock {} }
}
