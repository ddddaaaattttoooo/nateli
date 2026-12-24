import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

// First-boot welcome (CachyOS Hello style). Opened by shell.qml only while
// ~/.config/nateli/welcome-done is missing, or on demand: qs ipc call welcome show
FloatingWindow {
    id: win

    property bool remember: false
    property bool finished: false
    signal done()

    readonly property string doneFile: Quickshell.env("HOME") + "/.config/nateli/welcome-done"

    visible: true
    implicitWidth: 560
    implicitHeight: Math.max(440, body.implicitHeight + 56)
    color: Theme.bg
    title: I18n.t("Welcome to ") + Theme.productName

    // Closed once per user unless "Show at every login" is ticked. The marker is
    // written first: shell.qml unloads this window as soon as done() arrives.
    function finish(): void {
        if (win.finished) return
        win.finished = true
        win.visible = false
        if (win.remember) win.done()
        else mkdir.running = true
    }
    onClosed: win.finish()

    Process {
        id: mkdir
        command: ["mkdir", "-p", Quickshell.env("HOME") + "/.config/nateli"]
        onExited: exitCode => {
            if (exitCode === 0) mark.running = true
            else win.done()
        }
    }
    Process {
        id: mark
        command: ["touch", win.doneFile]
        onExited: win.done()
    }

    ColumnLayout {
        id: body
        anchors.fill: parent
        anchors.margins: 28
        spacing: 14

        // White logo file, drawn in the theme's text color so light themes show it too.
        Item {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: 80; implicitHeight: 80
            Image { id: logo; anchors.fill: parent; source: "file:///usr/share/nateli/nateli-logo-128.png"; sourceSize.width: 80; sourceSize.height: 80; fillMode: Image.PreserveAspectFit; visible: false }
            MultiEffect { anchors.fill: parent; source: logo; colorization: 1; colorizationColor: Theme.fg }
        }
        Text {
            textFormat: Text.PlainText
            text: (Theme.productName === "ნათელი" ? "კეთილი იყოს თქვენი მობრძანება · " : I18n.t("Welcome to ")) + Theme.productName
            color: Theme.fg
            font.family: Theme.font
            font.pixelSize: 24
            font.bold: true
        }
        Text {
            textFormat: Text.PlainText
            text: I18n.t("იყოს ნათელი · Let there be light")
            color: Theme.dim
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
        }
        Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Theme.border }

        Text {
            textFormat: Text.PlainText
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            text: I18n.t("Nothing below runs by itself. Update first, then set up your drivers and extras.")
            color: Theme.dim
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            SettingsButton {
                Layout.fillWidth: true
                Layout.preferredWidth: 1   // same weight: equal halves whatever the label length
                label: I18n.t("Update")
                onClicked: Quickshell.execDetached(["nateli-terminal", "-e", "nateli-update"])
            }
            SettingsButton {
                Layout.fillWidth: true
                Layout.preferredWidth: 1   // same weight: equal halves whatever the label length
                label: I18n.t("Drivers")
                onClicked: Quickshell.execDetached(["nateli-terminal", "-e", "sudo", "nateli-hw", "install"])
            }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            SettingsButton {
                Layout.fillWidth: true
                Layout.preferredWidth: 1   // same weight: equal halves whatever the label length
                label: I18n.t("Settings")
                onClicked: ShellState.openSettings()
            }
            SettingsButton {
                Layout.fillWidth: true
                Layout.preferredWidth: 1   // same weight: equal halves whatever the label length
                label: I18n.t("Health")
                onClicked: { ShellState.settingsPage = "Health"; ShellState.openSettings() }
            }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            SettingsButton {
                Layout.fillWidth: true
                Layout.preferredWidth: 1   // same weight: equal halves whatever the label length
                label: I18n.t("Help")
                onClicked: Quickshell.execDetached(["xdg-open", "https://github.com/ddddaaaattttoooo/nateli"])
            }
        }

        Item { Layout.fillHeight: true }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            Rectangle {
                implicitWidth: 16
                implicitHeight: 16
                radius: 3 * Theme.round
                color: "transparent"
                border.width: 1
                border.color: win.remember ? Theme.fg : Theme.border
                Text {
                    textFormat: Text.PlainText
                    anchors.centerIn: parent
                    visible: win.remember
                    text: "✓"
                    color: Theme.fg
                    font.family: Theme.font
                    font.pixelSize: 11
                }
                MouseArea { anchors.fill: parent; onClicked: win.remember = !win.remember }
            }
            Text {
                textFormat: Text.PlainText
                text: I18n.t("Show at every login")
                color: Theme.fg
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
                MouseArea { anchors.fill: parent; onClicked: win.remember = !win.remember }
            }
            Item { Layout.fillWidth: true }
            SettingsButton { label: I18n.t("Close"); onClicked: win.finish() }
        }
    }
}
