import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

SettingsPage {
    id: page
    title: I18n.t("Boot")

    // box follows /etc/default/grub until the user types
    onStatusChanged: if (!cmdline.activeFocus) cmdline.text = page.value("boot.cmdline", "")

    Text { textFormat: Text.PlainText; text: I18n.t("Menu timeout"); color: Theme.fg; font.family: Theme.font; font.pixelSize: 15 }
    Text {
        textFormat: Text.PlainText
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        text: I18n.t("Seconds the boot menu waits for a key before it starts the default entry. 0 waits for you.")
        color: Theme.dim
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
    }
    Flow {
        Layout.fillWidth: true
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

    Text { textFormat: Text.PlainText; text: I18n.t("Kernel command line"); color: Theme.fg; font.family: Theme.font; font.pixelSize: 15; Layout.topMargin: 8 }
    Text {
        textFormat: Text.PlainText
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

    // Secure Boot the Garuda way: after the restart the blue screen asks once for the password "nateli".
    property var sb: ({})
    property string sbMsg: ""
    Process {
        id: sbSetup
        command: ["pkexec", "nateli-secureboot", "enable"]
        onExited: (code) => {
            page.sbMsg = code === 0 ? I18n.t("Done. Restart, choose Enroll MOK, Continue, Yes, type the password nateli, Reboot. Then turn Secure Boot on in the firmware settings.")
                                    : I18n.t("Setting up Secure Boot did not work. Try again, or run sudo nateli-secureboot enable in a terminal to see why.")
            sbRead.running = true
        }
    }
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
    Text { textFormat: Text.PlainText; text: I18n.t("Secure Boot"); color: Theme.fg; font.family: Theme.font; font.pixelSize: 15; Layout.topMargin: 8 }
    Text {
        textFormat: Text.PlainText
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        text: page.sb.secureboot === "unsupported" ? I18n.t("This PC starts without UEFI Secure Boot support.")
            : "Now " + (page.sb.secureboot === "on" ? "on" : "off") + ". "
              + (page.sb["set-up"] === "yes"
                 ? (page.sb.key === "enrolled" ? I18n.t("Your key is enrolled; the boot loader is signed and only starts kernels it trusts, new ones too.")
                    : I18n.t("Set up, waiting for your key: restart and press a key on the blue screen."))
                 : I18n.t("Setting it up signs the boot loader (GRUB or Limine) with your own key so it only starts trusted kernels, and adds Microsoft's signed shim. Firmware keys stay untouched, so Windows keeps working."))
        color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize
    }
    RowLayout {
        visible: page.sb.secureboot !== undefined && page.sb.secureboot !== "unsupported"
        spacing: 8
        SettingsButton {
            visible: page.sb.key !== "enrolled"
            label: page.sb["set-up"] === "yes" ? I18n.t("Set up again") : I18n.t("Set up Secure Boot")
            selected: true
            enabled: !sbSetup.running
            onClicked: { page.sbMsg = I18n.t("Setting up…"); sbSetup.running = true }
        }
        SettingsButton {
            visible: page.sb["set-up"] === "yes"
            label: I18n.t("Remove")
            onClicked: page.run(["pkexec", "nateli-secureboot", "disable"])
        }
        SettingsButton { label: I18n.t("Refresh"); onClicked: sbRead.running = true }
    }
    Text {
        textFormat: Text.PlainText
        visible: page.sbMsg !== "" || (page.sb.key !== "enrolled" && page.sb.secureboot !== "unsupported")
        Layout.fillWidth: true; wrapMode: Text.Wrap
        text: page.sbMsg !== "" ? page.sbMsg : I18n.t("After the restart a blue screen asks once for a password: type nateli.")
        color: Theme.dim; font.family: Theme.font; font.pixelSize: 11
    }
    // Fortnite and other Easy Anti-Cheat v2 games: a separate firmware boot entry, not in the boot menu.
    // Shown when nateli-eac is installed: what is still missing, then one restart there.
    property var eac: ({})
    property bool eacAsk: false
    readonly property bool eacReady: eac.entry === "yes" && (eac.service || "") === "installed"
    readonly property bool eacTrusted: eac["secure boot"] === "on" && eac["cachyos certificate"] === "yes"
    Process {
        id: eacRead
        running: true
        command: ["sh", "-c", "nateli-eac status 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                const t = ({})
                for (const line of text.split("\n")) { const at = line.indexOf(": "); if (at > 0) t[line.slice(0, at)] = line.slice(at + 2) }
                page.eac = t
            }
        }
    }
    onMessageChanged: if (message === "") eacRead.running = true
    Text { textFormat: Text.PlainText; visible: page.eac.service !== undefined; Layout.topMargin: 10; text: I18n.t("Anti-cheat games"); color: Theme.fg; font.family: Theme.font; font.pixelSize: 15 }
    Text {
        textFormat: Text.PlainText
        visible: page.eac.service !== undefined
        Layout.fillWidth: true; wrapMode: Text.Wrap
        text: page.eacAsk ? I18n.t("Restart now? Save your work first. The restart after that starts Nateli as usual.")
            : !page.eacReady ? I18n.t("Fortnite and similar games need the anti-cheat start: Epic's anti-cheat service and CachyOS's signed kernel. Set up downloads both (about 170 MB).")
            : !page.eacTrusted ? I18n.t("Last step, once: set up Secure Boot above, then in the firmware settings (F2 or Del while starting) clear the Secure Boot keys (Setup Mode), start Nateli and press Add certificate. Then turn Secure Boot on.")
            : I18n.t("Fortnite and similar games need the anti-cheat start. Restart into it once; the next restart is normal Nateli again.")
        color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize
    }
    Text {
        textFormat: Text.PlainText
        visible: page.eacReady && (page.eac.tpm === "no" || page.eac.iommu === "off")
        Layout.fillWidth: true; wrapMode: Text.Wrap
        text: I18n.t("Also turn on in the firmware settings:") + (page.eac.tpm === "no" ? " TPM 2.0 (fTPM / PTT)" : "") + (page.eac.iommu === "off" ? " IOMMU (VT-d / AMD-Vi)" : "")
        color: Theme.dim; font.family: Theme.font; font.pixelSize: 11
    }
    RowLayout {
        visible: page.eac.service !== undefined
        spacing: 8
        SettingsButton { visible: !page.eacReady; label: I18n.t("Set up anti-cheat"); selected: true; onClicked: page.run(["pkexec", "sh", "-c", "nateli-eac setup && nateli-eac kernel"]) }
        SettingsButton { visible: page.eacReady && page.eac["cachyos certificate"] !== "yes"; label: I18n.t("Add certificate"); onClicked: page.run(["pkexec", "nateli-eac", "secureboot"]) }
        SettingsButton { visible: page.eacReady && !page.eacAsk; label: I18n.t("Restart for anti-cheat games"); selected: page.eacTrusted; onClicked: page.eacAsk = true }
        SettingsButton { visible: page.eacAsk; label: I18n.t("Yes, restart"); selected: true; onClicked: page.run(["pkexec", "nateli-eac", "boot"]) }
        SettingsButton { visible: page.eacAsk; label: I18n.t("No"); onClicked: page.eacAsk = false }
    }
    Item { Layout.fillHeight: true }   // keeps content at the top
}
