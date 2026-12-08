import QtQuick
import Quickshell.Services.UPower

BarText {
    readonly property var dev: UPower.displayDevice
    readonly property int percent: Math.round((dev?.percentage ?? 0) * 100)
    readonly property bool charging: dev?.state === UPowerDeviceState.Charging

    visible: dev?.isLaptopBattery ?? false
    text: (charging ? "󰂄 " : "󰁹 ") + percent + "%"
    color: !charging && percent <= 15 ? Theme.red : Theme.dim
}
