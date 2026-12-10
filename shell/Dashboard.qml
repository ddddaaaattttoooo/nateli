import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris

// Dashboard (top centre), as tiles: clock, now playing, calendar, system rings, notification history.
// Everything here only runs while it is open.
Overlay {
    id: dash
    onDismissed: ShellState.dashboardOpen = false

    SystemClock { id: clock; precision: SystemClock.Seconds }

    // --- system usage, read from /proc every 2 s while open ---
    property real cpu: 0
    property real ram: 0
    property string ramText: ""
    property real disk: 0
    property string diskText: ""
    property int temp: -1
    property string uptime: ""
    property var lastCpu: null

    FileView { id: statFile; path: "/proc/stat"; blockAllReads: true }
    FileView { id: memFile; path: "/proc/meminfo"; blockAllReads: true }
    FileView { id: upFile; path: "/proc/uptime"; blockAllReads: true }
    Process { id: tempProc; command: ["sh", "-c", "cat /sys/class/thermal/thermal_zone*/temp /sys/class/hwmon/hwmon*/temp1_input 2>/dev/null | sort -n | tail -1"]
        stdout: StdioCollector { onStreamFinished: dash.temp = text.trim() ? Math.round(+text.trim() / 1000) : -1 } }
    Process { id: diskProc; command: ["df", "-B1", "--output=used,size", "/"]
        stdout: StdioCollector { onStreamFinished: {
            const p = text.trim().split("\n").pop().trim().split(/\s+/)
            if (p.length === 2) { dash.disk = p[0] / p[1]; dash.diskText = (p[0] / 1073741824).toFixed(0) + " / " + dash.gb(p[1]) }
        } } }

    function gb(bytes) { const g = bytes / 1073741824; return g.toFixed(g >= 100 ? 0 : 1) + " GB" }
    function sample() {
        statFile.reload(); memFile.reload(); upFile.reload()
        const c = statFile.text().split("\n")[0].trim().split(/\s+/).slice(1).map(Number)
        const idle = c[3] + (c[4] || 0), total = c.reduce((a, b) => a + b, 0)
        if (lastCpu) dash.cpu = 1 - (idle - lastCpu.idle) / Math.max(1, total - lastCpu.total)
        lastCpu = { idle: idle, total: total }
        const m = {}
        for (const l of memFile.text().split("\n")) { const p = l.split(/:\s+/); if (p.length === 2) m[p[0]] = parseInt(p[1]) * 1024 }
        if (m.MemTotal) { dash.ram = 1 - m.MemAvailable / m.MemTotal; dash.ramText = ((m.MemTotal - m.MemAvailable) / 1073741824).toFixed(1) + " / " + gb(m.MemTotal) }
        const s = Math.floor(parseFloat(upFile.text()))
        dash.uptime = (s >= 86400 ? Math.floor(s / 86400) + "d " : "") + Math.floor(s % 86400 / 3600) + "h " + Math.floor(s % 3600 / 60) + "m"
        tempProc.running = true
        diskProc.running = true
    }
    Timer { interval: 2000; running: true; repeat: true; triggeredOnStart: true; onTriggered: dash.sample() }

    // --- calendar month shown ---
    property date month: new Date()

    readonly property string greeting: {
        const h = clock.date.getHours()
        return (h < 5 ? "Good night" : h < 12 ? "Good morning" : h < 18 ? "Good afternoon" : "Good evening")
    }

    // Tile: one rounded block of the dashboard.
    component Box: Rectangle {
        default property alias content: inner.data
        property int pad: 16
        Layout.fillWidth: true
        implicitHeight: inner.implicitHeight + pad * 2
        radius: 18
        color: Theme.bgAlt
        ColumnLayout { id: inner; anchors { fill: parent; margins: parent.pad } spacing: 8 }
    }

    // Ring gauge: value 0..1, big number in the middle, label under it.
    component Ring: ColumnLayout {
        id: ring
        property real value
        property string label
        property string detail
        spacing: 6
        Layout.fillWidth: true
        Layout.preferredWidth: 1   // equal columns
        Layout.maximumWidth: 100000   // a layout caps itself at its children's size otherwise
        Item {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: 74; implicitHeight: 74
            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: Theme.border; strokeWidth: 6; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                    PathAngleArc { centerX: 37; centerY: 37; radiusX: 32; radiusY: 32; startAngle: 0; sweepAngle: 360 }
                }
                ShapePath {
                    strokeColor: ring.value > 0.9 ? Theme.red : Theme.accent; strokeWidth: 6; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                    PathAngleArc { centerX: 37; centerY: 37; radiusX: 32; radiusY: 32; startAngle: -90
                                   sweepAngle: 360 * Math.min(1, Math.max(0.005, ring.value)) }
                }
            }
            Text { anchors.centerIn: parent; text: Math.round(ring.value * 100) + "%"; font.family: Theme.font; font.pixelSize: 15; font.bold: true; color: Theme.fg }
        }
        Text { Layout.alignment: Qt.AlignHCenter; text: ring.label; font.family: Theme.font; font.pixelSize: 11; font.bold: true; color: Theme.fg }
        Text { Layout.alignment: Qt.AlignHCenter; text: ring.detail; font.family: Theme.font; font.pixelSize: 9; color: Theme.dim }
    }

    Card {
        anchors { top: parent.top; horizontalCenter: parent.horizontalCenter; topMargin: 34 }
        width: 780
        height: grid.implicitHeight + 28
        radius: 24

        GridLayout {
            id: grid
            anchors { fill: parent; margins: 14 }
            columns: 2
            columnSpacing: 12; rowSpacing: 12

            // Clock
            Box {
                Layout.preferredWidth: 300; Layout.maximumWidth: 300
                Layout.fillHeight: true
                pad: 20
                Text { text: dash.greeting + (Quickshell.env("USER") ? ", " + Quickshell.env("USER") : ""); font.family: Theme.font; font.pixelSize: 12; color: Theme.dim }
                Row {
                    spacing: 6
                    Text { id: bigTime; text: Qt.formatTime(clock.date, "HH:mm"); font.family: Theme.font; font.pixelSize: 60; font.bold: true; color: Theme.fg }
                    Text { anchors.baseline: bigTime.baseline; text: Qt.formatTime(clock.date, "ss"); font.family: Theme.font; font.pixelSize: 16; color: Theme.dim }
                }
                Text { text: Qt.formatDate(clock.date, "dddd · d MMMM").toUpperCase(); font.family: Theme.font; font.pixelSize: 10; font.letterSpacing: 2; color: Theme.dim }
            }

            // Now playing, or a quiet placeholder so the grid keeps its shape
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                implicitHeight: 150
                MediaCard { anchors.fill: parent; large: true }
                Box {
                    anchors.fill: parent
                    visible: Mpris.players.values.length === 0
                    Item { Layout.fillHeight: true }
                    Text { Layout.alignment: Qt.AlignHCenter; text: "󰎊"; font.family: Theme.font; font.pixelSize: 26; color: Theme.border }
                    Text { Layout.alignment: Qt.AlignHCenter; text: "Nothing playing"; font.family: Theme.font; font.pixelSize: 11; color: Theme.dim }
                    Item { Layout.fillHeight: true }
                }
            }

            // Calendar
            Box {
                Layout.preferredWidth: 300; Layout.maximumWidth: 300
                Layout.fillHeight: true
                Layout.alignment: Qt.AlignTop
                RowLayout {
                    Layout.fillWidth: true
                    Layout.bottomMargin: 4
                    Text { Layout.fillWidth: true; text: Qt.formatDate(dash.month, "MMMM yyyy")
                           font.family: Theme.font; font.pixelSize: 13; font.bold: true; color: Theme.fg
                           MouseArea { anchors.fill: parent; onClicked: dash.month = new Date() } }
                    Repeater {
                        model: [{ t: "‹", d: -1 }, { t: "›", d: 1 }]
                        Rectangle {
                            required property var modelData
                            implicitWidth: 24; implicitHeight: 24; radius: 12
                            color: arrowMouse.containsMouse ? Theme.border : "transparent"
                            Text { anchors.centerIn: parent; text: parent.modelData.t; font.pixelSize: 16; color: Theme.fg }
                            MouseArea { id: arrowMouse; anchors.fill: parent; hoverEnabled: true
                                        onClicked: dash.month = new Date(dash.month.getFullYear(), dash.month.getMonth() + parent.modelData.d, 1) }
                        }
                    }
                }
                GridLayout {
                    Layout.fillWidth: true
                    columns: 7
                    rowSpacing: 2; columnSpacing: 2
                    Repeater {
                        model: ["M", "T", "W", "T", "F", "S", "S"]
                        Text { required property var modelData; text: modelData; Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter
                               font.family: Theme.font; font.pixelSize: 10; font.bold: true; color: Theme.dim }
                    }
                    Repeater {
                        // 6 weeks starting Monday on/before the 1st
                        model: 42
                        Rectangle {
                            required property int index
                            readonly property date first: new Date(dash.month.getFullYear(), dash.month.getMonth(), 1)
                            readonly property date day: new Date(first.getFullYear(), first.getMonth(), 1 - (first.getDay() + 6) % 7 + index)
                            readonly property bool today: day.toDateString() === clock.date.toDateString()
                            readonly property bool inMonth: day.getMonth() === dash.month.getMonth()
                            Layout.fillWidth: true
                            implicitHeight: 30
                            radius: 15
                            color: today ? Theme.accent : "transparent"
                            Text { anchors.centerIn: parent; text: parent.day.getDate(); font.family: Theme.font; font.pixelSize: 11; font.bold: parent.today
                                   color: parent.today ? Theme.bg : !parent.inMonth ? Theme.border : parent.index % 7 > 4 ? Theme.dim : Theme.fg }
                        }
                    }
                }
            }

            // Right: system rings, notifications
            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignTop
                spacing: 12
                Box {
                    RowLayout {
                        Layout.fillWidth: true
                        Ring { label: "CPU"; value: dash.cpu; detail: dash.temp >= 0 ? dash.temp + "°C" : " " }
                        Ring { label: "Memory"; value: dash.ram; detail: dash.ramText }
                        Ring { label: "Disk"; value: dash.disk; detail: dash.diskText }
                    }
                    Text { Layout.alignment: Qt.AlignHCenter; Layout.topMargin: 4; text: "󰔟  up " + dash.uptime; font.family: Theme.font; font.pixelSize: 10; color: Theme.dim }
                }
                Box {
                    RowLayout {
                        Layout.fillWidth: true
                        Text { text: "Notifications"; font.family: Theme.font; font.pixelSize: 12; font.bold: true; color: Theme.fg; Layout.fillWidth: true }
                        Text { visible: ShellState.history.count > 0; text: "Clear all"; font.family: Theme.font; font.pixelSize: 10; color: Theme.dim
                               MouseArea { anchors { fill: parent; margins: -6 } onClicked: ShellState.history.clear() } }
                    }
                    Text { visible: ShellState.history.count === 0; Layout.alignment: Qt.AlignHCenter; Layout.topMargin: 6; Layout.bottomMargin: 6
                           text: "󰂚  All caught up"; font.family: Theme.font; font.pixelSize: 11; color: Theme.dim }
                    ListView {
                        Layout.fillWidth: true
                        Layout.preferredHeight: Math.min(contentHeight, 200)
                        visible: ShellState.history.count > 0
                        clip: true
                        spacing: 6
                        model: ShellState.history
                        delegate: Rectangle {
                            required property string app
                            required property string summary
                            required property string body
                            required property string time
                            width: ListView.view.width
                            implicitHeight: nt.implicitHeight + 16
                            radius: 12
                            color: Theme.bg
                            ColumnLayout {
                                id: nt
                                anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 10 }
                                spacing: 2
                                RowLayout {
                                    Text { text: summary; font.family: Theme.font; font.pixelSize: 11; font.bold: true; color: Theme.fg; elide: Text.ElideRight; Layout.fillWidth: true }
                                    Text { text: time; font.family: Theme.font; font.pixelSize: 10; color: Theme.dim }
                                }
                                Text { visible: body !== ""; text: body; font.family: Theme.font; font.pixelSize: 10; color: Theme.dim
                                       wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight; Layout.fillWidth: true; textFormat: Text.PlainText }
                            }
                        }
                    }
                }
            }
        }
    }
}
