//@ pragma UseQApplication
import QtQuick
import Quickshell

// Nateli shell: one bar per screen. Popups and the settings window load only when opened (T28).
ShellRoot {
    Variants {
        model: Quickshell.screens
        Bar {}
    }
}
