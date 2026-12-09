import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

// Dashboard (top centre): big clock, calendar, now playing, system usage, notification history.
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
            if (p.length === 2) { dash.disk = p[0] / p[1]; dash.diskText = dash.gb(p[0]) + " / " + dash.gb(p[1]) }
        } } }

    function gb(bytes) { return (bytes / 1073741824).toFixed(1) + " GB" }
    function sample() {
        statFile.reload(); memFile.reload(); upFile.reload()
        const c = statFile.text().split("\n")[0].trim().split(/\s+/).slice(1).map(Number)
        const idle = c[3] + (c[4] || 0), total = c.reduce((a, b) => a + b, 0)
        if (lastCpu) dash.cpu = 1 - (idle - lastCpu.idle) / Math.max(1, total - lastCpu.total)
        lastCpu = { idle: idle, total: total }
        const m = {}
        for (const l of memFile.text().split("\n")) { const p = l.split(/:\s+/); if (p.length === 2) m[p[0]] = parseInt(p[1]) * 1024 }
        if (m.MemTotal) { dash.ram = 1 - m.MemAvailable / m.MemTotal; dash.ramText = gb(m.MemTotal - m.MemAvailable) + " / " + gb(m.MemTotal) }
        const s = Math.floor(parseFloat(upFile.text()))
        dash.uptime = (s >= 86400 ? Math.floor(s / 86400) + "d " : "") + Math.floor(s % 86400 / 3600) + "h " + Math.floor(s % 3600 / 60) + "m"
        tempProc.running = true
        diskProc.running = true
    }
    Timer { interval: 2000; running: true; repeat: true; triggeredOnStart: true; onTriggered: dash.sample() }

    // --- calendar month shown ---
    property date month: new Date()

    component Meter: ColumnLayout {
        property string label
        property real value
        property string detail
        spacing: 4
        Layout.fillWidth: true
        RowLayout {
            Layout.fillWidth: true
            Text { text: parent.parent.label; font.family: Theme.font; font.pixelSize: 11; color: Theme.dim; Layout.fillWidth: true }
            Text { text: parent.parent.detail; font.family: Theme.font; font.pixelSize: 11; color: Theme.fg }
        }
        Rectangle {
            Layout.fillWidth: true; implicitHeight: 6; radius: 3; color: Theme.bgAlt
            Rectangle { width: parent.width * Math.min(1, Math.max(0, parent.parent.value)); height: parent.height; radius: 3
                        color: parent.parent.value > 0.9 ? Theme.red : Theme.accent }
        }
    }

    Card {
        anchors { top: parent.top; horizontalCenter: parent.horizontalCenter; topMargin: 34 }
        width: 760
        height: grid.implicitHeight + 40

        RowLayout {
            id: grid
            anchors { fill: parent; margins: 20 }
            spacing: 20

            // Left: clock, calendar
            ColumnLayout {
                Layout.preferredWidth: 310
                Layout.maximumWidth: 310
                Layout.alignment: Qt.AlignTop
                spacing: 10
                Text { text: Qt.formatTime(clock.date, "HH:mm"); font.family: Theme.font; font.pixelSize: 56; font.bold: true; color: Theme.fg }
                Text { text: Qt.formatDate(clock.date, "dddd, d MMMM yyyy"); font.family: Theme.font; font.pixelSize: 13; color: Theme.dim }
                Item { implicitHeight: 6 }
                RowLayout {
                    Layout.fillWidth: true
                    Text { text: "‹"; font.pixelSize: 18; color: Theme.fg
                           MouseArea { anchors.fill: parent; onClicked: dash.month = new Date(dash.month.getFullYear(), dash.month.getMonth() - 1, 1) } }
                    Text { Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; text: Qt.formatDate(dash.month, "MMMM yyyy")
                           font.family: Theme.font; font.pixelSize: 13; font.bold: true; color: Theme.fg
                           MouseArea { anchors.fill: parent; onClicked: dash.month = new Date() } }
                    Text { text: "›"; font.pixelSize: 18; color: Theme.fg
                           MouseArea { anchors.fill: parent; onClicked: dash.month = new Date(dash.month.getFullYear(), dash.month.getMonth() + 1, 1) } }
                }
                GridLayout {
                    Layout.fillWidth: true
                    columns: 7
                    rowSpacing: 4; columnSpacing: 4
                    Repeater {
                        model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]
                        Text { required property var modelData; text: modelData; Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter
                               font.family: Theme.font; font.pixelSize: 10; color: Theme.dim }
                    }
                    Repeater {
                        // 6 weeks starting Monday on/before the 1st
                        model: 42
                        Rectangle {
                            required property int index
                            readonly property date first: new Date(dash.month.getFullYear(), dash.month.getMonth(), 1)
                            readonly property date day: new Date(first.getFullYear(), first.getMonth(), 1 - (first.getDay() + 6) % 7 + index)
                            readonly property bool today: day.toDateString() === clock.date.toDateString()
                            Layout.fillWidth: true
                            implicitHeight: 28
                            radius: 14
                            color: today ? Theme.accent : "transparent"
                            Text { anchors.centerIn: parent; text: parent.day.getDate(); font.family: Theme.font; font.pixelSize: 11
                                   color: parent.today ? Theme.bg : parent.day.getMonth() === dash.month.getMonth() ? Theme.fg : Theme.border }
                        }
                    }
                }
            }

            // Right: media, system, notifications
            ColumnLayout {
                Layout.fillWidth: true
                Layout.preferredWidth: 390
                Layout.alignment: Qt.AlignTop
                spacing: 14
                MediaCard { large: true }
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: sys.implicitHeight + 24
                    radius: 12
                    color: "transparent"
                    border.color: Theme.border
                    ColumnLayout {
                        id: sys
                        anchors { fill: parent; margins: 12 }
                        spacing: 10
                        Meter { label: "CPU"; value: dash.cpu; detail: Math.round(dash.cpu * 100) + "%" + (dash.temp >= 0 ? "  ·  " + dash.temp + "°C" : "") }
                        Meter { label: "Memory"; value: dash.ram; detail: dash.ramText }
                        Meter { label: "Disk"; value: dash.disk; detail: dash.diskText }
                        Text { text: "Up " + dash.uptime; font.family: Theme.font; font.pixelSize: 10; color: Theme.dim }
                    }
                }
                RowLayout {
                    Layout.fillWidth: true
                    Text { text: "Notifications"; font.family: Theme.font; font.pixelSize: 12; font.bold: true; color: Theme.fg; Layout.fillWidth: true }
                    Text { visible: ShellState.history.count > 0; text: "Clear"; font.family: Theme.font; font.pixelSize: 11; color: Theme.dim
                           MouseArea { anchors.fill: parent; onClicked: ShellState.history.clear() } }
                }
                Text { visible: ShellState.history.count === 0; text: "Nothing new"; font.family: Theme.font; font.pixelSize: 11; color: Theme.dim }
                ListView {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.min(contentHeight, 220)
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
                        radius: 10
                        color: Theme.bgAlt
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
