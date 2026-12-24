import QtQuick

// Bar weather (opt-in: add it in Settings > Bar and dock). Asks open-meteo.com every 30 minutes,
// sending only the place's coordinates; nothing until a place is picked.
BarText {
    id: w
    property string label: ""
    readonly property bool shown: label !== ""
    visible: shown
    text: label
    // WMO weather codes to Nerd Font icons.
    function icon(code: int): string {
        return code === 0 ? "󰖙" : code <= 2 ? "󰖕" : code === 3 ? "󰖐" : code <= 48 ? "󰖑"
             : code <= 67 ? "󰖗" : code <= 77 ? "󰖘" : code <= 82 ? "󰖖" : code <= 86 ? "󰖘" : "󰖓"
    }
    function refresh(): void {
        if (ShellState.weatherPlace === "") { label = ""; return }
        const r = new XMLHttpRequest()
        r.onreadystatechange = () => {
            if (r.readyState !== XMLHttpRequest.DONE || r.status !== 200) return
            const c = JSON.parse(r.responseText).current
            w.label = w.icon(c.weather_code) + " " + Math.round(c.temperature_2m) + "°"
        }
        r.open("GET", "https://api.open-meteo.com/v1/forecast?latitude=" + ShellState.weatherLat + "&longitude=" + ShellState.weatherLon
               + "&current=temperature_2m,weather_code" + (ShellState.weatherFahrenheit ? "&temperature_unit=fahrenheit" : ""))
        r.send()
    }
    Component.onCompleted: refresh()
    Connections {
        target: ShellState
        function onWeatherLatChanged() { w.refresh() }
        function onWeatherFahrenheitChanged() { w.refresh() }
    }
    Timer { interval: 30 * 60 * 1000; running: true; repeat: true; onTriggered: w.refresh() }
    // Click: open its settings (the place is also used by Follow the sun in Themes).
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: { ShellState.settingsPage = "Bar and dock"; ShellState.openSettings() }
    }
}
