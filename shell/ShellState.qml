pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Shared shell state: which panel is open, Do Not Disturb, caffeine, notification history.
Singleton {
    property bool dashboardOpen: false
    property bool controlOpen: false
    property bool overviewOpen: false   // open windows (Overview.qml)
    property int overviewSteps: 0   // Tab presses it has not moved by yet
    property bool dnd: false
    // Game mode: nateli-game-mode (run by GameMode) writes this file while a game runs; "dnd" inside =
    // Do not disturb until the game ends, then back to what it was.
    property bool gaming: false
    property bool gameDnd: false
    property bool dndBeforeGame: false
    FileView {
        id: gameFlag
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/nateli-game"
        printErrors: false
        onLoaded: { gameDnd = text().trim() === "dnd"; gaming = true }
        onLoadFailed: gaming = false
    }
    Timer { interval: 2000; running: true; repeat: true; onTriggered: gameFlag.reload() }
    onGamingChanged: {
        if (gaming && gameDnd) { dndBeforeGame = dnd; dnd = true }
        else if (!gaming && gameDnd) { dnd = dndBeforeGame; gameDnd = false }
    }
    property bool caffeine: false
    // true in the standalone Settings app on desktops (KDE, XFCE, ...): hide window-manager-only options.
    property bool desktopApp: false
    // Newest first, at most 50: { app, summary, body, time }
    property ListModel history: ListModel {}

    function toggleDashboard(): void { controlOpen = false; overviewOpen = false; dashboardOpen = !dashboardOpen }
    function toggleControl(): void { dashboardOpen = false; overviewOpen = false; controlExpand = ""; controlOpen = !controlOpen }
    // Control center with the Wi-Fi or Bluetooth list already slid open ("wifi" / "bt").
    property string controlExpand: ""
    function openControl(section: string): void { dashboardOpen = false; overviewOpen = false; controlExpand = section; controlOpen = true }
    function closeAll(): void { overviewOpen = false; dashboardOpen = false; controlOpen = false }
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
    property alias clock12h: widgets.clock12h
    property alias clockSeconds: widgets.clockSeconds
    property alias barDate: widgets.barDate
    property alias popupSeconds: widgets.popupSeconds
    property alias barAutohide: widgets.barAutohide
    property alias barRight: widgets.barRight
    property alias barLeft: widgets.barLeft
    property alias barCenter: widgets.barCenter
    property alias barWorkspaces: widgets.barWorkspaces
    property alias barTitle: widgets.barTitle
    property alias barOffScreens: widgets.barOffScreens
    property alias font: widgets.font
    property alias fontSize: widgets.fontSize
    property alias round: widgets.round
    property alias dock: widgets.dock
    property alias dockPinned: widgets.dockPinned
    property alias dockAutohide: widgets.dockAutohide
    property alias weatherPlace: widgets.weatherPlace
    property alias weatherLat: widgets.weatherLat
    property alias weatherLon: widgets.weatherLon
    property alias weatherFahrenheit: widgets.weatherFahrenheit
    // Time as the user wants it (Settings > Look > Clock): 21:05 or 9:05 PM, optionally with seconds.
    function time(d, seconds) {
        return Qt.formatTime(d, (clock12h ? "h:mm" : "HH:mm") + (seconds ? ":ss" : "") + (clock12h ? " AP" : ""))
    }
    function hours(d) { return clock12h ? String((d.getHours() + 11) % 12 + 1) : Qt.formatTime(d, "HH") }  // Qt's "h" is 24-hour without "AP"
    property alias barStyle: widgets.barStyle
    property alias workspaceStyle: widgets.workspaceStyle
    property alias barSize: widgets.barSize
    property alias barMargin: widgets.barMargin
    property alias barOpacity: widgets.barOpacity
    property alias barPills: widgets.barPills
    property alias barSpacing: widgets.barSpacing
    property alias barText: widgets.barText
    property alias barLogo: widgets.barLogo
    property alias barBorder: widgets.barBorder
    property alias barOled: widgets.barOled
    property alias settingsSimple: widgets.settingsSimple
    // Room pop-out panels leave for the bar.
    readonly property int edgeTop: !barHidden && barPosition === "top" ? barSize + 12 : 10
    readonly property int edgeRight: !barHidden && barPosition === "right" ? barSize + 28 : 10
    readonly property int edgeBottom: !barHidden && barPosition === "bottom" ? barSize + 12 : 10
    readonly property int edgeLeft: !barHidden && barPosition === "left" ? barSize + 28 : 10
    readonly property bool barVertical: barPosition === "left" || barPosition === "right"
    // Pop-outs open next to the bar: on its side, and at the bottom when its buttons are there.
    readonly property bool panelLeft: !barHidden && barPosition === "left"
    readonly property bool panelBottom: !barHidden && (barPosition === "bottom" || barVertical)
    readonly property string barSep: barVertical ? "\n" : " "   // icon over number on a side bar
    // Several settings at once are written once: a reload between two writes would bring back the old values.
    property bool holding: false
    function together(change): void { holding = true; change(); holding = false; widgetsFile.writeAdapter() }
    function saveWidgets(): void { widgetsFile.writeAdapter() }
    FileView {
        id: widgetsFile
        path: Quickshell.env("HOME") + "/.config/nateli/widgets.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onAdapterUpdated: if (!holding) Qt.callLater(saveWidgets)   // once for all changes made together: re-reading between them undid some
        JsonAdapter {
            id: widgets
            property bool clock: false   // off until switched on in Settings > Toggles
            property bool media: false
            property string clockStyle: "stacked"   // stacked | line | small
            property bool system: false
            property bool calendar: false
            property bool barHidden: false
            property string barPosition: "top"      // top | bottom | left | right
            property string barStyle: "solid"       // solid | floating | clear | islands
            property int barSize: 28                 // bar height (side bars are 12 wider)
            property int barMargin: 6                // gap to the screen edge when floating or islands
            property real barOpacity: 1              // bar background: 1 solid .. 0.5 see-through
            property bool barPills: false            // each item on its own rounded piece
            property int barSpacing: 14              // space between items
            property real barText: 1                 // bar text size
            property bool barLogo: true              // Nateli logo (opens the app launcher)
            property bool barBorder: true            // thin line around a floating bar
            property bool barOled: false             // OLED care: black, gray, keeps moving, off when away
            property bool settingsSimple: false      // Settings shows only the everyday pages
            property bool clock12h: false            // 12-hour with AM/PM, everywhere
            property bool clockSeconds: false        // seconds in the bar
            property string barDate: "full"          // full (Thu 10 Dec) | short (10/12) | none
            property int popupSeconds: 5             // notification popups; 0 = stay until closed
            // Optional extras, all off until switched on (Settings > Look / Bar / Dock / Weather).
            property bool barAutohide: false         // bar slides in when the pointer touches its edge
            property var barRight: ["media", "tray", "updates", "network", "volume", "battery", "notifications", "control"]
            property var barLeft: []                 // items after the workspaces and title
            property var barCenter: []               // items next to the clock
            property bool barWorkspaces: true
            property string workspaceStyle: "numbers" // numbers | dots | icons
            property bool barTitle: true
            property var barOffScreens: []           // screen names without a bar
            property string font: ""                 // "" = Hack
            property int fontSize: 11
            property real round: 1                   // corner roundness: 0 sharp .. 1.5 round
            property bool dock: false
            property var dockPinned: []              // desktop entry ids
            property bool dockAutohide: false
            property string weatherPlace: ""         // shown name, e.g. "Tbilisi, Georgia"
            property real weatherLat: 0
            property real weatherLon: 0
            property bool weatherFahrenheit: false
        }
    }
    // Page the settings window opens on ("Health", ...); empty = home. Read once when it opens.
    property string settingsPage: ""
    function remember(n): void {
        history.insert(0, { app: n.appName || "", summary: n.summary || "", body: n.body || "",
                            time: time(new Date(), false) })
        while (history.count > 50) history.remove(history.count - 1)
    }
}
