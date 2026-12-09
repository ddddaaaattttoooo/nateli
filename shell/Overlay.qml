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
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "nateli-panel"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    MouseArea { anchors.fill: parent; onClicked: overlay.dismissed() }
    Item {
        id: holder
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: overlay.dismissed()
    }
}
