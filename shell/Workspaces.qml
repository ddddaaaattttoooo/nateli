import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.I3
import Quickshell.Widgets

// Workspaces in the bar: Sway (i3 IPC), Niri (niri msg event-stream) and River tags (river-bedload).
// Nothing on driftwm: it is one endless canvas. Focused = filled, with windows = bright, empty = dim.
// Click switches to it. `vertical` stacks them for a bar on the left or right.
// Icons style: the icon of the app focused on each workspace (Sway, i3 and Niri; River tags show numbers).
Item {
    id: root
    property bool vertical: false
    readonly property string desk: (Quickshell.env("XDG_CURRENT_DESKTOP") || "").toLowerCase()
    readonly property string wm: desk.includes("sway") || desk === "i3" ? "sway" : desk.includes("niri") ? "niri" : desk.includes("river") ? "river" : ""
    // [{ n: number shown, focused, occupied, app: app id for the icons style ("" = none), go: () => switch }]
    property var items: []
    // i3 speaks the same IPC as Sway; only the tool differs (swaymsg needs -r for raw JSON, i3-msg prints JSON).
    readonly property var msg: desk === "i3" ? ["i3-msg"] : ["swaymsg", "-r"]
    visible: wm !== "" && items.length > 0
    implicitWidth: vertical ? 20 : row.implicitWidth
    implicitHeight: vertical ? col.implicitHeight : 20

    // --- Sway ---
    function swayUpdate() {
        items = I3.workspaces.values.slice().sort((a, b) => a.number - b.number).map(w => ({
            n: w.number > 0 ? w.number : w.name, focused: w.focused, occupied: true, app: swayApps[w.name] ?? "",
            go: () => I3.dispatch("workspace " + (w.number > 0 ? "number " + w.number : w.name)) }))
    }
    // Icons: which app is focused on each workspace, from the window tree (only read for the icons style).
    property var swayApps: ({})
    readonly property bool icons: ShellState.workspaceStyle === "icons"
    function swayFocusedApp(node) {
        // Follow the focus order down to a window: app_id on Wayland, class on X11 apps.
        while (node && (node.nodes?.length || node.floating_nodes?.length)) {
            const kids = (node.nodes ?? []).concat(node.floating_nodes ?? [])
            node = kids.find(k => k.id === node.focus?.[0]) ?? kids[0]
        }
        return node && node.type !== "workspace" ? (node.app_id || node.window_properties?.class || "") : ""
    }
    Process {
        id: swayTree
        command: root.msg.concat(["-t", "get_tree"])
        stdout: StdioCollector {
            onStreamFinished: {
                let t; try { t = JSON.parse(text) } catch (err) { return }
                const apps = {}
                for (const o of t.nodes ?? []) for (const w of o.nodes ?? []) if (w.type === "workspace") apps[w.name] = root.swayFocusedApp(w)
                root.swayApps = apps
                root.swayUpdate()
            }
        }
    }
    // Window opened, closed or focused (Quickshell's I3 connection only reports workspace events).
    Process {
        running: root.wm === "sway" && root.icons
        command: root.msg.concat(["-m", "-t", "subscribe", "[\"window\", \"workspace\"]"])
        stdout: SplitParser { onRead: _ => { if (!swayTree.running) swayTree.running = true } }
        onRunningChanged: if (running) swayTree.running = true
    }
    Connections {
        target: root.wm === "sway" ? I3 : null
        function onRawEvent() { Qt.callLater(root.swayUpdate) }
        function onFocusedWorkspaceChanged() { Qt.callLater(root.swayUpdate) }
    }
    Component.onCompleted: if (wm === "sway") swayUpdate()

    // --- Niri: keep the workspace list from the event stream ---
    property var niriWs: []
    property var niriWin: ({})   // window id -> app id
    function niriUpdate() {
        items = niriWs.slice().sort((a, b) => (a.output || "").localeCompare(b.output || "") || a.idx - b.idx).map(w => ({
            n: w.idx, focused: w.is_focused, occupied: w.active_window_id !== null && w.active_window_id !== undefined,
            app: root.niriWin[w.active_window_id] ?? "",
            go: () => Quickshell.execDetached(["niri", "msg", "action", "focus-workspace", String(w.idx)]) }))
    }
    Process {
        running: root.wm === "niri"
        command: ["niri", "msg", "--json", "event-stream"]
        stdout: SplitParser {
            onRead: line => {
                let e; try { e = JSON.parse(line) } catch (err) { return }
                if (e.WorkspacesChanged) root.niriWs = e.WorkspacesChanged.workspaces
                else if (e.WorkspaceActivated) {
                    const id = e.WorkspaceActivated.id, ws = root.niriWs.find(w => w.id === id)
                    root.niriWs = root.niriWs.map(w => Object.assign({}, w, {
                        is_active: w.output === ws?.output ? w.id === id : w.is_active,
                        is_focused: e.WorkspaceActivated.focused ? w.id === id : w.is_focused }))
                } else if (e.WorkspaceActiveWindowChanged) {
                    const a = e.WorkspaceActiveWindowChanged
                    root.niriWs = root.niriWs.map(w => w.id === a.workspace_id ? Object.assign({}, w, { active_window_id: a.active_window_id }) : w)
                } else if (e.WindowsChanged) {
                    const m = {}; for (const w of e.WindowsChanged.windows) m[w.id] = w.app_id ?? ""; root.niriWin = m
                } else if (e.WindowOpenedOrChanged) {
                    const w = e.WindowOpenedOrChanged.window; root.niriWin = Object.assign({}, root.niriWin, { [w.id]: w.app_id ?? "" })
                } else if (e.WindowClosed) {
                    const m = Object.assign({}, root.niriWin); delete m[e.WindowClosed.id]; root.niriWin = m
                } else return
                root.niriUpdate()
            }
        }
    }

    // --- River: tags 1-9, shown when focused or holding windows ---
    Process {
        running: root.wm === "river"
        command: ["river-bedload", "-minified", "-watch", "tags"]   // its -h says -minfied, but it takes -minified
        stdout: SplitParser {
            onRead: line => {
                let d; try { d = JSON.parse(line) } catch (err) { return }
                root.items = root.riverItems(d)
            }
        }
    }
    function riverItems(d) {
        // river-bedload: [ { "output", "id", "focused", "occupied", "urgent" }, ... ] one entry per tag per output.
        const merged = {}
        for (const t of (Array.isArray(d) ? d : [])) {
            const m = merged[t.id] ?? { focused: false, occupied: false }
            merged[t.id] = { focused: m.focused || !!t.focused, occupied: m.occupied || !!t.occupied || !!t.urgent }
        }
        const list = []
        for (let n = 1; n <= 9; n++) {
            const t = merged[n]
            if (t && (t.focused || t.occupied))
                list.push({ n: n, focused: t.focused, occupied: t.occupied, app: "",
                            go: () => Quickshell.execDetached(["riverctl", "set-focused-tags", String(1 << (n - 1))]) })
        }
        return list
    }

    component Pill: Rectangle {
        required property var modelData
        readonly property bool hollow: ShellState.barOled && modelData.focused   // OLED care: a filled shape would burn in
        readonly property bool dot: ShellState.workspaceStyle === "dots"
        // Reading applications.values makes this look up again once the app list has loaded (it loads on first use).
        readonly property var entry: root.icons && modelData.app && DesktopEntries.applications.values.length > 0
                                     ? (DesktopEntries.byId(modelData.app) ?? DesktopEntries.heuristicLookup(modelData.app)) : null
        readonly property int s: dot ? 10 : 20
        width: root.vertical ? s : (modelData.focused ? s + 10 : s)
        height: root.vertical ? (modelData.focused ? s + 10 : s) : s
        radius: dot ? s / 2 : 10 * Theme.round
        color: hollow ? "transparent" : modelData.focused ? Theme.accent : dot ? (modelData.occupied ? Theme.fg : Theme.border) : "transparent"
        border.width: hollow ? 1 : 0; border.color: Theme.accent
        Behavior on width { enabled: !ShellState.gaming; NumberAnimation { duration: 120 } }
        Behavior on height { enabled: !ShellState.gaming; NumberAnimation { duration: 120 } }
        Text {
            textFormat: Text.PlainText
            anchors.centerIn: parent
            visible: !parent.dot && !icon.visible
            text: parent.modelData.n
            font.family: Theme.font; font.pixelSize: 10; font.bold: parent.modelData.focused
            color: parent.hollow ? Theme.fg : parent.modelData.focused ? Theme.bg : parent.modelData.occupied ? Theme.fg : Theme.dim
        }
        IconImage {
            id: icon
            anchors.centerIn: parent
            implicitSize: 14
            visible: parent.entry !== null
            source: parent.entry ? Quickshell.iconPath(parent.entry.icon ?? "", "application-x-executable") : ""
        }
        MouseArea { anchors.fill: parent; onClicked: parent.modelData.go() }
    }
    Row { id: row; visible: !root.vertical; spacing: 2; anchors.verticalCenter: parent.verticalCenter; Repeater { model: root.vertical ? [] : root.items; Pill {} } }
    Column { id: col; visible: root.vertical; spacing: 2; anchors.horizontalCenter: parent.horizontalCenter; Repeater { model: root.vertical ? root.items : []; Pill {} } }
}
