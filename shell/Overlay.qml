import QtQuick
import Quickshell
import Quickshell.Wayland

// Full-screen transparent layer for a pop-out panel: clicking outside or Esc closes it.
// Children go into `content`, placed by the panel (top right, top centre...).
PanelWindow {
    id: overlay
    default property alias content: holder.data
    signal dismissed()

    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    focusable: true   // X11 (i3): take the keyboard so Esc and typing reach the panel
    // Wayland: above fullscreen windows, keyboard held while open. Set here, not as attached
    // properties: those fail to load on X11 and the whole panel would never show.
    Component.onCompleted: if (Quickshell.env("WAYLAND_DISPLAY")) {
        overlay.WlrLayershell.layer = WlrLayer.Overlay
        overlay.WlrLayershell.keyboardFocus = WlrKeyboardFocus.Exclusive
    }

    MouseArea { anchors.fill: parent; onClicked: overlay.dismissed() }
    Item {
        id: holder
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: overlay.dismissed()
    }
}
