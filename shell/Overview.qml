import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets

// Window overview (Super+Tab, Alt+Tab): every open window as a picture, last used first. Keep the key held and tap
// Tab to move, let go to switch. After a quick tap it stays open: click or Enter goes there, typing searches,
// a middle click or Delete closes it. The list and pictures come from nateli-windows; River and labwc have no pictures.
Overlay {
    id: over
    onDismissed: ShellState.overviewOpen = false
    property var windows: []
    property var pictures: ({})
    property var spaces: []
    property bool listed: false
    property string search: ""
    property string current: ""
    readonly property bool plain: ["river", "labwc"].indexOf(Desktop.name) >= 0
    readonly property var shown: {
        const q = search.toLowerCase()
        return (plain ? riverWindows : windows).filter(w => (w.title + " " + w.app).toLowerCase().includes(q))
    }
    readonly property var riverWindows: !plain ? [] : ToplevelManager.toplevels.values.map((t, i) => (
        { id: String(i), title: t.title || "", app: t.appId || "", space: "", focused: t.activated, w: 16, h: 10, top: t }))
    readonly property int at: Math.max(0, shown.findIndex(w => w.id === current))
    property string here: ""

    Process {
        id: lister
        running: !over.plain
        command: ["nateli-windows", "list"]
        property var found: []
        stdout: SplitParser {
            onRead: line => {
                let m; try { m = JSON.parse(line) } catch (e) { return }
                if (m.spaces) {
                    over.spaces = m.spaces; over.here = m.here; for (const w of lister.found) if (w.picture) over.pictures[w.id] = { url: "file://" + w.picture, scale: w.scale }
                    over.windows = lister.found.sort((a, b) => (a.used ?? 0) - (b.used ?? 0)); over.ready()
                } else if (m.title === undefined) over.pictures = Object.assign({}, over.pictures, { [m.id]: { url: "file://" + m.picture, scale: m.scale } })
                else lister.found.push(m)
            }
        }
    }
    Component.onCompleted: if (plain) ready()

    // Super+Tab again while it is open; presses from before the list arrived are caught up on.
    property bool held: false   // opened or moved with the key: letting go of Super or Alt switches
    function ready(): void {
        listed = true
        current = (shown.find(w => w.focused) ?? shown[0] ?? {}).id ?? ""
        cycle()
    }
    function cycle(): void {
        if (!listed || !ShellState.overviewSteps) return
        const by = ShellState.overviewSteps
        ShellState.overviewSteps = 0
        if (shown.length) current = shown[(((at + by) % shown.length) + shown.length) % shown.length].id
        held = true
        if (letGo) go(shown[at])
    }
    property bool letGo: false   // the key was released before the list was there
    Connections { target: ShellState; function onOverviewStepsChanged() { over.cycle() } }

    function close(): void { ShellState.overviewOpen = false }
    function go(w): void {
        if (!w) return
        close()
        if (w.top) w.top.activate()
        else Quickshell.execDetached(["nateli-windows", "focus", w.id])
    }
    function shut(w): void {
        if (!w) return
        if (w.top) { w.top.close(); return }
        Quickshell.execDetached(["nateli-windows", "close", w.id])
        const i = at
        windows = windows.filter(x => x.id !== w.id)
        current = (shown[Math.min(i, shown.length - 1)] ?? {}).id ?? ""
    }
    function step(by: int): void { if (shown.length) current = shown[(at + by + shown.length) % shown.length].id }
    // Up and down: the window in the next row that is closest sideways.
    function jump(dir: int): void {
        const from = places[at]
        if (!from) return
        const rows = places.map((p, i) => ({ p: p, i: i })).filter(x => dir > 0 ? x.p.y > from.y + 1 : x.p.y < from.y - 1)
        if (!rows.length) return
        const y = dir > 0 ? Math.min(...rows.map(x => x.p.y)) : Math.max(...rows.map(x => x.p.y))
        const mid = from.x + from.w / 2
        const best = rows.filter(x => x.p.y === y).sort((a, b) => Math.abs(a.p.x + a.p.w / 2 - mid) - Math.abs(b.p.x + b.p.w / 2 - mid))[0]
        current = shown[best.i].id
    }

    // Rows of equal height, as large as fits: tries 1, 2, 3... rows and keeps the biggest pictures.
    readonly property int gap: 28
    property real shade: listed ? 1 : 0   // fades in once there is something to show
    Behavior on shade { NumberAnimation { duration: 90 } }
    readonly property int label: 34
    readonly property var places: {
        const n = shown.length, W = area.width, H = area.height
        if (!n || W <= 0 || H <= 0) return []
        const ratio = shown.map(w => Math.max(0.5, Math.min(3, w.w / Math.max(1, w.h))))
        let best = null
        for (let rows = 1; rows <= n; rows++) {
            const per = Math.ceil(n / rows), lines = []
            for (let i = 0; i < n; i += per) lines.push(ratio.slice(i, i + per))
            let h = Math.min((H - (lines.length - 1) * gap) / lines.length - label, H * 0.62)
            for (const l of lines) h = Math.min(h, (W - (l.length - 1) * gap) / l.reduce((a, b) => a + b, 0))
            if (!best || h > best.h) best = { h: h, lines: lines }
        }
        const h = Math.max(40, best.h), total = best.lines.length * (h + label) + (best.lines.length - 1) * gap
        const out = []
        let y = (H - total) / 2
        for (const l of best.lines) {
            let x = (W - l.reduce((a, b) => a + b * h, 0) - (l.length - 1) * gap) / 2
            for (const r of l) { out.push({ x: Math.round(x), y: Math.round(y), w: Math.round(r * h), h: Math.round(h) }); x += r * h + gap }
            y += h + label + gap
        }
        return out
    }

    Rectangle { anchors.fill: parent; color: Theme.bg; opacity: 0.78 * over.shade }
    Item {
        id: keys
        anchors.fill: parent
        focus: true
        // The overlay moves its content into the window after this is made: take the focus then.
        Window.onWindowChanged: Qt.callLater(() => keys.forceActiveFocus())
        Window.onActiveChanged: if (Window.active) keys.forceActiveFocus()
        Keys.onPressed: e => {
            if (e.key === Qt.Key_Escape) { if (over.search) over.search = ""; else over.close() }
            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) over.go(over.shown[over.at])
            else if (e.key === Qt.Key_Right || e.key === Qt.Key_Tab) over.step(1)
            else if (e.key === Qt.Key_Left || e.key === Qt.Key_Backtab) over.step(-1)
            else if (e.key === Qt.Key_Down) over.jump(1)
            else if (e.key === Qt.Key_Up) over.jump(-1)
            else if (e.key === Qt.Key_Delete) over.shut(over.shown[over.at])
            else if (e.key === Qt.Key_Backspace) over.search = over.search.slice(0, -1)
            else if (e.text && e.text >= " " && !(e.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))) over.search += e.text
            else return
            if (!over.shown.some(w => w.id === over.current)) over.current = (over.shown[0] ?? {}).id ?? ""
            e.accepted = true
        }
        Keys.onReleased: e => {
            if ([Qt.Key_Super_L, Qt.Key_Super_R, Qt.Key_Meta, Qt.Key_Alt].indexOf(e.key) < 0) return
            e.accepted = true
            if (!over.listed) over.letGo = true
            else if (over.held) over.go(over.shown[over.at])
        }
    }

    Text {
        textFormat: Text.PlainText
        anchors.horizontalCenter: parent.horizontalCenter
        y: 26; opacity: over.shade
        text: over.search ? "󰍉  " + over.search : I18n.t("Type to search")
        color: over.search ? Theme.fg : Theme.dim; font.family: Theme.font; font.pixelSize: 16
    }
    Text {
        textFormat: Text.PlainText
        anchors.centerIn: parent
        visible: over.listed && over.shown.length === 0
        text: over.search ? I18n.t("No window with that name") : I18n.t("No open windows")
        color: Theme.dim; font.family: Theme.font; font.pixelSize: 18
    }

    Item {
        id: area
        opacity: over.shade
        anchors { fill: parent; leftMargin: 60; rightMargin: 60; topMargin: 68; bottomMargin: foot.visible ? 88 : 40 }
        Repeater {
            model: over.places.length === over.shown.length ? over.shown : []
            Item {
                id: win
                required property var modelData
                required property int index
                readonly property var place: over.places[index] ?? { x: 0, y: 0, w: 0, h: 0 }
                readonly property bool on: modelData.id === over.current
                readonly property string icon: Quickshell.iconPath(DesktopEntries.heuristicLookup(modelData.app)?.icon || modelData.app, true)
                x: place.x; y: place.y; width: place.w; height: place.h + over.label
                Accessible.role: Accessible.Button
                Accessible.name: modelData.title || modelData.app
                Rectangle {
                    id: face
                    width: parent.width; height: win.place.h
                    radius: 10 * Theme.round
                    color: Theme.bgAlt
                    IconImage { visible: shot.status !== Image.Ready && win.icon !== ""; anchors.centerIn: parent; implicitSize: Math.min(72, face.height * 0.5); source: win.icon }
                    Text { textFormat: Text.PlainText; visible: shot.status !== Image.Ready && win.icon === ""; anchors.centerIn: parent; text: "󰖲"; color: Theme.dim; font.family: Theme.font; font.pixelSize: 44 }
                    ClippingRectangle {
                        anchors.fill: parent
                        radius: face.radius
                        color: "transparent"
                        // GNOME apps draw an empty edge around themselves: the picture is larger than the window, cut it off.
                        Image {
                            id: shot
                            readonly property var got: over.pictures[win.modelData.id]
                            readonly property real zoom: face.width / Math.max(1, win.modelData.w) / (got?.scale ?? 1)
                            anchors.centerIn: parent
                            width: Math.max(face.width, sourceSize.width * zoom); height: Math.max(face.height, sourceSize.height * zoom)
                            source: got?.url ?? ""; cache: false; asynchronous: true; fillMode: Image.PreserveAspectFit; mipmap: true; retainWhileLoading: true
                        }
                    }
                    Rectangle { anchors.fill: parent; radius: face.radius; color: Qt.alpha(Theme.bg, win.on ? 0 : 0.35); border.width: 1; border.color: Theme.border
                        Behavior on color { ColorAnimation { duration: 110 } } }
                }
                Row {
                    y: win.place.h + 9
                    spacing: 8
                    IconImage { visible: win.icon !== ""; anchors.verticalCenter: parent.verticalCenter; implicitSize: 18; source: win.icon }
                    Text {
                        textFormat: Text.PlainText
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.min(implicitWidth, win.width - 30)
                        elide: Text.ElideRight
                        text: win.modelData.title || win.modelData.app
                        color: win.on ? Theme.fg : Theme.dim; font.family: Theme.font; font.pixelSize: 14; font.bold: win.on
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                    // Only a real move picks: the pointer may just happen to lie there when it opens.
                    property point first: Qt.point(-1, -1)
                    onPositionChanged: m => { if (first.x < 0) first = Qt.point(m.x, m.y); else if (Math.abs(m.x - first.x) + Math.abs(m.y - first.y) > 3) over.current = win.modelData.id }
                    onExited: first = Qt.point(-1, -1)
                    onClicked: m => m.button === Qt.MiddleButton ? over.shut(win.modelData) : over.go(win.modelData)
                }
            }
        }
    }

    // The frame around the picked window slides along.
    Rectangle {
        id: frame
        readonly property var place: over.places[over.at] ?? null
        property bool placed: false   // the first time it is just there
        visible: place !== null && over.places.length === over.shown.length
        onVisibleChanged: Qt.callLater(() => placed = visible)
        parent: area
        x: (place?.x ?? 0) - 4; y: (place?.y ?? 0) - 4; width: (place?.w ?? 0) + 8; height: (place?.h ?? 0) + 8
        radius: 13 * Theme.round
        color: "transparent"; border.width: 3; border.color: Theme.accent
        component Slide: NumberAnimation { duration: 120; easing.type: Easing.OutCubic }
        Behavior on x { enabled: frame.placed; Slide {} }
        Behavior on y { enabled: frame.placed; Slide {} }
        Behavior on width { enabled: frame.placed; Slide {} }
        Behavior on height { enabled: frame.placed; Slide {} }
    }

    // Workspaces, the one you are on bright.
    Row {
        id: foot
        opacity: over.shade
        visible: over.spaces.length > 1
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 28 }
        spacing: 18
        Repeater {
            model: over.spaces
            Rectangle {
                id: space
                required property string modelData
                readonly property bool on: modelData === over.here
                width: Math.max(36, no.implicitWidth + 20); height: 36; radius: 18
                color: go.containsMouse ? Theme.bgAlt : "transparent"
                border.width: on ? 3 : 1; border.color: on ? Theme.accent : Theme.dim
                Text { id: no; textFormat: Text.PlainText; anchors.centerIn: parent; text: space.modelData; color: space.on ? Theme.fg : Theme.dim; font.family: Theme.font; font.pixelSize: 14 }
                MouseArea { id: go; anchors.fill: parent; hoverEnabled: true; onClicked: { over.close(); Quickshell.execDetached(["nateli-windows", "space", space.modelData]) } }
            }
        }
    }
}
