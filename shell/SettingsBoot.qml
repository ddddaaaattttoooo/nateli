import QtQuick
import QtQuick.Layouts

SettingsPage {
    id: page
    title: "Boot"

    // The command line box follows /etc/default/grub until the user types in it.
    onStatusChanged: if (!cmdline.activeFocus) cmdline.text = page.value("boot.cmdline", "")

    Text { text: "Menu timeout"; color: Theme.fg; font.family: Theme.font; font.pixelSize: 15 }
    Text {
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        text: "Seconds the boot menu waits for a key before it starts the default entry. 0 waits for you."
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

    Text { text: "Kernel command line"; color: Theme.fg; font.family: Theme.font; font.pixelSize: 15; Layout.topMargin: 8 }
    Text {
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        text: "Passed to the kernel at every boot, e.g. quiet splash nowatchdog. Letters, digits and . _ = , : / - only."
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
            radius: 4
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
            label: "Save"
            onClicked: page.run(["nateli-ctl", "boot", "set", "cmdline", cmdline.text])
        }
    }
}
