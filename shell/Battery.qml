import QtQuick
import Quickshell.Services.UPower

BarText {
    readonly property var dev: UPower.displayDevice
    readonly property int percent: Math.round((dev?.percentage ?? 0) * 100)   // Quickshell: 0..1 (energy / capacity)
    readonly property bool charging: dev?.state === UPowerDeviceState.Charging

    readonly property bool shown: dev?.isLaptopBattery ?? false
    visible: shown
    text: (charging ? "󰂄" : "󰁹") + ShellState.barSep + percent + "%"
    color: !charging && percent <= 15 ? Theme.red : Theme.dim
}
