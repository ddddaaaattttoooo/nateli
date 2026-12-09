import QtQuick
import QtQuick.Layouts
import Quickshell

// First-boot welcome (CachyOS Hello style). Opened by shell.qml only while
// ~/.config/nateli/welcome-done is missing, or on demand: qs ipc call welcome show
FloatingWindow {
    id: win
    required property var settingsToggle
    property bool remember: false
    property bool finished: false
    signal closed()

    readonly property string doneFile: Quickshell.env("HOME") + "/.config/nateli/welcome-done"

    visible: true
    width: 560
    height: 440
    color: Theme.bg
    title: "Welcome to " + Theme.productName

    // Closed once per user unless "Show at every login" is ticked. The marker is
    // written first: shell.qml unloads this window as soon as closed() arrives.
    function finish(): void {
        if (win.finished) return
        win.finished = true
        win.visible = false
        if (win.remember) win.closed()
        else mkdir.running = true
    }
    onClosing: win.finish()

    Process {
        id: mkdir
        command: ["mkdir", "-p", Quickshell.env("HOME") + "/.config/nateli"]
        onExited: exitCode => {
            if (exitCode === 0) mark.running = true
            else win.closed()
        }
    }
    Process {
        id: mark
        command: ["touch", win.doneFile]
        onExited: win.closed()
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 28
        spacing: 14

        Image {
            Layout.alignment: Qt.AlignHCenter
            source: "file:///usr/share/nateli/nateli-logo-128.png"
            sourceSize.width: 80; sourceSize.height: 80
            fillMode: Image.PreserveAspectFit
        }
        Text {
            text: (Theme.productName === "ნათელი" ? "კეთილი იყოს თქვენი მობრძანება · " : "Welcome to ") + Theme.productName
            color: Theme.fg
            font.family: Theme.font
            font.pixelSize: 24
            font.bold: true
        }
        Text {
            text: "იყოს ნათელი · Let there be light"
            color: Theme.dim
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
        }
        Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Theme.border }

        Text {
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            text: "Nothing below runs by itself. Update first, then set up your drivers and extras."
            color: Theme.dim
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            SettingsButton {
                Layout.fillWidth: true
                label: "Update"
                onClicked: Quickshell.execDetached(["nateli-terminal", "-e", "nateli-update"])
            }
            SettingsButton {
                Layout.fillWidth: true
                label: "Drivers"
                onClicked: Quickshell.execDetached(["nateli-terminal", "-e", "sudo", "nateli-hw", "install"])
            }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            SettingsButton {
                Layout.fillWidth: true
                label: "Extras and settings"
                onClicked: win.settingsToggle()
            }
            SettingsButton {
                Layout.fillWidth: true
                label: "Health"
                onClicked: win.settingsToggle()
            }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            SettingsButton {
                Layout.fillWidth: true
                label: "Help"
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
                radius: 3
                color: "transparent"
                border.width: 1
                border.color: win.remember ? Theme.fg : Theme.border
                Text {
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
                text: "Show at every login"
                color: Theme.fg
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
                MouseArea { anchors.fill: parent; onClicked: win.remember = !win.remember }
            }
            Item { Layout.fillWidth: true }
            SettingsButton { label: "Close"; onClicked: win.finish() }
        }
    }
}
