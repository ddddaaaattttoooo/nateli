import QtQuick
import Quickshell
import Quickshell.Wayland

// Full-screen transparent layer for a pop-out panel: clicking outside or Esc closes it.
// Children go into `content`, placed by the panel (top right, top centre...).
// Wayland: a layer-shell panel. X11 (i3): a borderless floating window over the screen, placed
// by the i3 config (title nateli-panel); a panel window would be a dock there and squeeze every window.
Scope {
    id: overlay
    default property alias content: holder.data
    signal dismissed()
    readonly property bool x11: !Quickshell.env("WAYLAND_DISPLAY")

    // Lives here and moves into whichever window loads.
    Item {
        id: body
        MouseArea { anchors.fill: parent; onClicked: overlay.dismissed() }
        Item {
            id: holder
            anchors.fill: parent
            focus: true
            Keys.onEscapePressed: overlay.dismissed()
        }
    }
    function adopt(win) {
        body.parent = win.contentItem
        body.anchors.fill = win.contentItem
        holder.forceActiveFocus()
    }

    LazyLoader {
        active: !overlay.x11
        PanelWindow {
            id: panel
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "nateli-panel"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            Component.onCompleted: overlay.adopt(panel)
        }
    }
    LazyLoader {
        active: overlay.x11
        FloatingWindow {
            id: floating
            title: "nateli-panel"
            implicitWidth: Quickshell.screens[0]?.width ?? 1280
            implicitHeight: Quickshell.screens[0]?.height ?? 800
            color: "transparent"
            Component.onCompleted: overlay.adopt(floating)
        }
    }
}
