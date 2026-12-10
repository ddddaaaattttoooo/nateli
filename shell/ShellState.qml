pragma Singleton
import QtQuick
import Quickshell

// Shared shell state: which panel is open, Do Not Disturb, caffeine, notification history.
Singleton {
    property bool dashboardOpen: false
    property bool controlOpen: false
    property bool dnd: false
    property bool caffeine: false
    // Newest first, at most 50: { app, summary, body, time }
    property ListModel history: ListModel {}

    function toggleDashboard(): void { controlOpen = false; dashboardOpen = !dashboardOpen }
    function toggleControl(): void { dashboardOpen = false; controlOpen = !controlOpen }
    function closeAll(): void { dashboardOpen = false; controlOpen = false }
    signal openSettings()
    // Page the settings window opens on ("Health", ...); empty = home. Read once when it opens.
    property string settingsPage: ""
    function remember(n): void {
        history.insert(0, { app: n.appName || "", summary: n.summary || "", body: n.body || "",
                            time: Qt.formatTime(new Date(), "HH:mm") })
        while (history.count > 50) history.remove(history.count - 1)
    }
}
