pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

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
    // Desktop widgets on the wallpaper (Settings > Toggles), saved in ~/.config/nateli/widgets.json.
    property alias widgetClock: widgets.clock
    property alias widgetMedia: widgets.media
    property alias widgetClockStyle: widgets.clockStyle
    property alias widgetSystem: widgets.system
    property alias widgetCalendar: widgets.calendar
    // Bar hidden with Super+B (kept across logins, same file).
    property alias barHidden: widgets.barHidden
    property alias barPosition: widgets.barPosition
    property alias barStyle: widgets.barStyle
    // Room pop-out panels leave for the bar.
    readonly property int edgeTop: !barHidden && barPosition === "top" ? 40 : 10
    readonly property int edgeRight: !barHidden && barPosition === "right" ? 56 : 10
    readonly property bool barVertical: barPosition === "left" || barPosition === "right"
    readonly property string barSep: barVertical ? "\n" : " "   // icon over number on a side bar
    FileView {
        path: Quickshell.env("HOME") + "/.config/nateli/widgets.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        JsonAdapter {
            id: widgets
            property bool clock: false   // off until switched on in Settings > Toggles
            property bool media: false
            property string clockStyle: "stacked"   // stacked | line | small
            property bool system: false
            property bool calendar: false
            property bool barHidden: false
            property string barPosition: "top"      // top | bottom | left | right
            property string barStyle: "solid"       // solid | floating | clear
        }
    }
    // Page the settings window opens on ("Health", ...); empty = home. Read once when it opens.
    property string settingsPage: ""
    function remember(n): void {
        history.insert(0, { app: n.appName || "", summary: n.summary || "", body: n.body || "",
                            time: Qt.formatTime(new Date(), "HH:mm") })
        while (history.count > 50) history.remove(history.count - 1)
    }
}
