import QtQuick
import QtQuick.Layouts

SettingsPage {
    id: page
    title: I18n.t("Performance")
    readonly property var serviceNames: ({
        "nateli-zram": "Compressed RAM (zram)", "nateli-snaptimer": "Automatic snapshots", "nateli-firewall": "Firewall",
        "nateli-trim": "Weekly SSD trim", "earlyoom": "Out-of-memory guard", "irqbalance": "CPU interrupt balancing",
        "power-profiles-daemon": "Power profiles", "ananicy-cpp": "Process priorities (ananicy)", "scx-loader": "CPU scheduler (sched_ext)",
        "grub-btrfs": "Snapshots in the boot menu", "bluetoothd": "Bluetooth", "cupsd": "Printing" })
    ColumnLayout {
        Layout.fillWidth: true
        Text { textFormat: Text.PlainText; text: I18n.t("Services"); color: Theme.fg; font.family: Theme.font; font.pixelSize: 15 }
        Repeater {
            model: Object.keys(page.status).filter(key => key.startsWith("service.")).map(key => key.slice(8))
            RowLayout {
                required property string modelData
                Layout.fillWidth: true
                Text { textFormat: Text.PlainText; Layout.fillWidth: true; text: page.serviceNames[parent.modelData] ? I18n.t(page.serviceNames[parent.modelData]) : parent.modelData; color: Theme.fg; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                SettingsButton {
                    label: page.value("service." + parent.modelData, "off") === "on" ? I18n.t("On") : I18n.t("Off")
                    selected: page.value("service." + parent.modelData, "off") === "on"
                    onClicked: page.run(["nateli-ctl", "service", selected ? "off" : "on", parent.modelData])
                }
            }
        }
        Text { textFormat: Text.PlainText; text: I18n.t("Power profile"); color: Theme.fg; font.family: Theme.font; font.pixelSize: 15; Layout.topMargin: 8 }
        Flow {
            Layout.fillWidth: true
            spacing: 8
            Repeater {
                model: ["performance", "balanced", "power-saver"]
                SettingsButton {
                    required property string modelData
                    label: modelData
                    selected: page.value("power", "balanced") === modelData
                    onClicked: page.run(["nateli-ctl", "power", modelData])
                }
            }
        }
        Text { textFormat: Text.PlainText; text: I18n.t("Scheduler"); color: Theme.fg; font.family: Theme.font; font.pixelSize: 15; Layout.topMargin: 8 }
        Text {
            textFormat: Text.PlainText
            visible: page.value("scheduler.running", "") !== ""
            text: I18n.t("Running now: ") + page.value("scheduler.running", "")
            color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize
        }
        Flow {
            Layout.fillWidth: true
            spacing: 8
            Repeater {
                model: ["off", "lavd", "bpfland", "cosmos", "flash", "p2dq", "rusty"]
                SettingsButton {
                    required property string modelData
                    label: modelData
                    selected: page.value("scheduler", "off") === modelData
                    onClicked: page.run(["nateli-ctl", "scheduler", modelData])
                }
            }
        }
        Flow {
            Layout.fillWidth: true
            spacing: 8
            Repeater {
                model: ["Auto", "Gaming", "PowerSave", "LowLatency", "Server"]
                SettingsButton {
                    required property string modelData
                    label: modelData
                    visible: page.value("scheduler", "off") !== "off"
                    selected: page.value("scheduler.mode", "Auto") === modelData
                    onClicked: {
                        const scheduler = page.value("scheduler", "off")
                        page.run(["nateli-ctl", "scheduler", scheduler === "off" ? "lavd" : scheduler, modelData])
                    }
                }
            }
        }
    }
    Item { Layout.fillHeight: true }   // keeps everything at the top
}
