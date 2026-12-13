import QtQuick
import Quickshell
import Quickshell.Io

// CPU, memory, disk, temperature and uptime, read from /proc every 2 s while this exists
// (the dashboard and the desktop system widget create one only while shown).
Item {
    id: info
    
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
        stdout: StdioCollector { onStreamFinished: info.temp = text.trim() ? Math.round(+text.trim() / 1000) : -1 } }
    Process { id: diskProc; command: ["df", "-B1", "--output=used,size", "/"]
        stdout: StdioCollector { onStreamFinished: {
            const p = text.trim().split("\n").pop().trim().split(/\s+/)
            if (p.length === 2) { info.disk = p[0] / p[1]; info.diskText = (p[0] / 1073741824).toFixed(0) + " / " + info.gb(p[1]) }
        } } }

    function gb(bytes) { const g = bytes / 1073741824; return g.toFixed(g >= 100 ? 0 : 1) + " GB" }
    function sample() {
        statFile.reload(); memFile.reload(); upFile.reload()
        const c = statFile.text().split("\n")[0].trim().split(/\s+/).slice(1).map(Number)
        const idle = c[3] + (c[4] || 0), total = c.reduce((a, b) => a + b, 0)
        if (lastCpu) info.cpu = 1 - (idle - lastCpu.idle) / Math.max(1, total - lastCpu.total)
        lastCpu = { idle: idle, total: total }
        const m = {}
        for (const l of memFile.text().split("\n")) { const p = l.split(/:\s+/); if (p.length === 2) m[p[0]] = parseInt(p[1]) * 1024 }
        if (m.MemTotal) { info.ram = 1 - m.MemAvailable / m.MemTotal; info.ramText = ((m.MemTotal - m.MemAvailable) / 1073741824).toFixed(1) + " / " + gb(m.MemTotal) }
        const s = Math.floor(parseFloat(upFile.text()))
        info.uptime = (s >= 86400 ? Math.floor(s / 86400) + "d " : "") + Math.floor(s % 86400 / 3600) + "h " + Math.floor(s % 3600 / 60) + "m"
        tempProc.running = true
        diskProc.running = true
    }
    Timer { interval: 2000; running: !ShellState.gaming; repeat: true; triggeredOnStart: true; onTriggered: info.sample() }   // paused while a game runs
}
