import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

SettingsPage {
    id: page
    title: I18n.t("Boot")

    // The command line box follows /etc/default/grub until the user types in it.
    onStatusChanged: if (!cmdline.activeFocus) cmdline.text = page.value("boot.cmdline", "")

    Text { text: I18n.t("Menu timeout"); color: Theme.fg; font.family: Theme.font; font.pixelSize: 15 }
    Text {
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        text: I18n.t("Seconds the boot menu waits for a key before it starts the default entry. 0 waits for you.")
        color: Theme.dim
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
    }
    Flow {
        spacing: 8
        Repeater {
            model: [0, 3, 5, 10, 20, 30]
            SettingsButton {
                required property int modelData
                label: modelData + " s"
                selected: page.value("boot.timeout", "5") === "" + modelData
                onClicked: page.run(["nateli-ctl", "boot", "set", "timeout", "" + modelData])
            }
        }
    }

    Text { text: I18n.t("Kernel command line"); color: Theme.fg; font.family: Theme.font; font.pixelSize: 15; Layout.topMargin: 8 }
    Text {
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        text: I18n.t("Passed to the kernel at every boot, e.g. quiet splash nowatchdog. Letters, digits and . _ = , : / - only.")
        color: Theme.dim
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
    }
    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 34
            radius: 4 * Theme.round
            color: Theme.bgAlt
            border.color: cmdline.activeFocus ? Theme.fg : Theme.border
            TextInput {
                id: cmdline
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 10
                verticalAlignment: TextInput.AlignVCenter
                color: Theme.fg
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
                clip: true
                selectByMouse: true
                onAccepted: page.run(["nateli-ctl", "boot", "set", "cmdline", text])
            }
        }
        SettingsButton {
            label: I18n.t("Save")
            onClicked: page.run(["nateli-ctl", "boot", "set", "cmdline", cmdline.text])
        }
    }

    // Secure Boot (nateli-secureboot): runs in a terminal because it asks for a one-time password.
    property var sb: ({})
    Process {
        id: sbRead
        running: true
        command: ["nateli-secureboot", "status"]
        stdout: StdioCollector {
            onStreamFinished: {
                const t = ({})
                for (const line of text.split("\n")) { const at = line.indexOf("="); if (at > 0) t[line.slice(0, at)] = line.slice(at + 1) }
                page.sb = t
            }
        }
    }
    Text { text: I18n.t("Secure Boot"); color: Theme.fg; font.family: Theme.font; font.pixelSize: 15; Layout.topMargin: 8 }
    Text {
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        text: page.sb.secureboot === "unsupported" ? I18n.t("This PC starts without UEFI Secure Boot support.")
            : "Now " + (page.sb.secureboot === "on" ? "on" : "off") + ". "
              + (page.sb["set-up"] === "yes"
                 ? (page.sb.key === "enrolled" ? "Your key is enrolled; the boot loader is signed and only starts kernels it trusts, new ones too."
                    : "Set up, waiting for your key: restart and press a key on the blue screen within 10 seconds.")
                 : "Setting it up signs the boot loader (GRUB or Limine) with your own key so it only starts trusted kernels, and adds Microsoft's signed shim. Firmware keys stay untouched, so Windows keeps working.")
        color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize
    }
    RowLayout {
        visible: page.sb.secureboot !== undefined && page.sb.secureboot !== "unsupported"
        spacing: 8
        SettingsButton {
            label: page.sb["set-up"] === "yes" ? I18n.t("Set up again") : I18n.t("Set up Secure Boot")
            selected: page.sb["set-up"] !== "yes"
            onClicked: Quickshell.execDetached(["nateli-terminal", "-e", "sh", "-c", "sudo nateli-secureboot enable; echo; read -p 'Press Enter to close' x"])
        }
        SettingsButton {
            visible: page.sb["set-up"] === "yes"
            label: I18n.t("Remove")
            onClicked: Quickshell.execDetached(["nateli-terminal", "-e", "sh", "-c", "sudo nateli-secureboot disable; echo; read -p 'Press Enter to close' x"])
        }
        SettingsButton { label: I18n.t("Refresh"); onClicked: sbRead.running = true }
    }
    Item { Layout.fillHeight: true }   // keeps everything at the top
}
