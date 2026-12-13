import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.I3

// Workspaces in the bar: Sway (i3 IPC), Niri (niri msg event-stream) and River tags (river-bedload).
// Nothing on driftwm: it is one endless canvas. Focused = filled, with windows = bright, empty = dim.
// Click switches to it. `vertical` stacks them for a bar on the left or right.
Item {
    id: root
    property bool vertical: false
    readonly property string desk: (Quickshell.env("XDG_CURRENT_DESKTOP") || "").toLowerCase()
    readonly property string wm: desk.includes("sway") ? "sway" : desk.includes("niri") ? "niri" : desk.includes("river") ? "river" : ""
    // [{ n: number shown, focused, occupied, go: () => switch }]
    property var items: []
    visible: wm !== "" && items.length > 0
    implicitWidth: vertical ? 20 : row.implicitWidth
    implicitHeight: vertical ? col.implicitHeight : 20

    // --- Sway ---
    function swayUpdate() {
        items = I3.workspaces.values.slice().sort((a, b) => a.number - b.number).map(w => ({
            n: w.number > 0 ? w.number : w.name, focused: w.focused, occupied: true,
            go: () => I3.dispatch("workspace " + (w.number > 0 ? "number " + w.number : w.name)) }))
    }
    Connections {
        target: root.wm === "sway" ? I3 : null
        function onRawEvent() { Qt.callLater(root.swayUpdate) }
        function onFocusedWorkspaceChanged() { Qt.callLater(root.swayUpdate) }
    }
    Component.onCompleted: if (wm === "sway") swayUpdate()

    // --- Niri: keep the workspace list from the event stream ---
    property var niriWs: []
    function niriUpdate() {
        items = niriWs.slice().sort((a, b) => (a.output || "").localeCompare(b.output || "") || a.idx - b.idx).map(w => ({
            n: w.idx, focused: w.is_focused, occupied: w.active_window_id !== null && w.active_window_id !== undefined,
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
                list.push({ n: n, focused: t.focused, occupied: t.occupied,
                            go: () => Quickshell.execDetached(["riverctl", "set-focused-tags", String(1 << (n - 1))]) })
        }
        return list
    }

    component Pill: Rectangle {
        required property var modelData
        readonly property bool dot: ShellState.workspaceStyle === "dots"
        readonly property int s: dot ? 10 : 20
        width: root.vertical ? s : (modelData.focused ? s + 10 : s)
        height: root.vertical ? (modelData.focused ? s + 10 : s) : s
        radius: dot ? s / 2 : 10 * Theme.round
        color: modelData.focused ? Theme.accent : dot ? (modelData.occupied ? Theme.fg : Theme.border) : "transparent"
        Behavior on width { NumberAnimation { duration: 120 } }
        Behavior on height { NumberAnimation { duration: 120 } }
        Text {
            anchors.centerIn: parent
            visible: !parent.dot
            text: parent.modelData.n
            font.family: Theme.font; font.pixelSize: 10; font.bold: parent.modelData.focused
            color: parent.modelData.focused ? Theme.bg : parent.modelData.occupied ? Theme.fg : Theme.dim
        }
        MouseArea { anchors.fill: parent; onClicked: parent.modelData.go() }
    }
    Row { id: row; visible: !root.vertical; spacing: 2; anchors.verticalCenter: parent.verticalCenter; Repeater { model: root.vertical ? [] : root.items; Pill {} } }
    Column { id: col; visible: root.vertical; spacing: 2; anchors.horizontalCenter: parent.horizontalCenter; Repeater { model: root.vertical ? root.items : []; Pill {} } }
}
