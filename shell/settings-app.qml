//@ pragma UseQApplication
import QtQuick
import Quickshell

// Standalone Nateli Settings (for KDE, XFCE, LXQt, Cinnamon): the shell's settings window
// without the window-manager-only pages. Started by nateli-settings-app.
ShellRoot {
    SettingsWindow {
        nateliOnly: true
        onClosing: Qt.quit()
    }
}
