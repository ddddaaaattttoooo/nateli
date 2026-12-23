import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Notifications

// Notification popups (top right) for the window manager sessions.
// The popup window exists only while there is something to show.
Scope {
    id: root
    readonly property bool x11: !Quickshell.env("WAYLAND_DISPLAY")

    NotificationServer {
        id: server
        bodySupported: true
        actionsSupported: true
        keepOnReload: false
        onNotification: n => {
            ShellState.remember(n)
            // Do not disturb: only critical ones pop up; the rest wait in the dashboard.
            if (ShellState.dnd && n.urgency !== NotificationUrgency.Critical) return
            n.tracked = true
            // Critical ones stay until clicked; others go after the app's timeout, else Settings > Notifications (0 = stay).
            if (n.urgency !== NotificationUrgency.Critical && (n.expireTimeout > 0 || ShellState.popupSeconds > 0)) {
                const t = Qt.createQmlObject('import QtQuick; Timer {}', root)
                t.interval = n.expireTimeout > 0 ? n.expireTimeout * 1000 : ShellState.popupSeconds * 1000
                t.triggered.connect(() => { if (n.tracked) n.expire(); t.destroy() })
                t.start()
            }
        }
    }

    LazyLoader {
        active: server.trackedNotifications.values.length > 0 && !root.x11
        PanelWindow {
            id: popups
            anchors { top: true; right: !ShellState.panelLeft; left: ShellState.panelLeft }
            margins { top: ShellState.edgeTop; right: ShellState.edgeRight; left: ShellState.edgeLeft }
            exclusionMode: ExclusionMode.Ignore
            // Wayland: above fullscreen windows (attached properties would fail to load on X11).
            Component.onCompleted: if (Quickshell.env("WAYLAND_DISPLAY")) popups.WlrLayershell.layer = WlrLayer.Overlay
            implicitWidth: 340
            implicitHeight: column.implicitHeight
            color: "transparent"

            Popups { id: column }
        }
    }
    // X11 (i3): borderless floating window over the screen (a panel window would be a dock
    // there and squeeze every window); only the cards take clicks. Placed by the i3 config.
    LazyLoader {
        active: server.trackedNotifications.values.length > 0 && root.x11
        FloatingWindow {
            title: "nateli-popup"
            implicitWidth: Quickshell.screens[0]?.width ?? 1280
            implicitHeight: Quickshell.screens[0]?.height ?? 800
            color: "transparent"
            mask: Region { item: cards }
            Popups { id: cards; anchors { top: parent.top; right: ShellState.panelLeft ? undefined : parent.right; left: ShellState.panelLeft ? parent.left : undefined; topMargin: ShellState.edgeTop; rightMargin: ShellState.edgeRight; leftMargin: ShellState.edgeLeft } }
        }
    }
    component Popups: ColumnLayout {
        width: 340
        spacing: 8
        Repeater {
            model: server.trackedNotifications.values.slice(-5)   // newest five
            Rectangle {
                required property var modelData
                Layout.fillWidth: true
                implicitHeight: body.implicitHeight + 24
                radius: 10 * Theme.round
                color: Theme.bg
                border.color: modelData.urgency === NotificationUrgency.Critical ? Theme.red : Theme.border
                ColumnLayout {
                    id: body
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
                    spacing: 4
                    Text {
                        textFormat: Text.PlainText
                        Layout.fillWidth: true
                        text: modelData.summary
                        color: Theme.fg; font.family: Theme.font; font.pixelSize: Theme.fontSize; font.bold: true
                        elide: Text.ElideRight
                    }
                    Text {
                        Layout.fillWidth: true
                        visible: text !== ""
                        text: modelData.body
                        textFormat: Text.PlainText   // never render markup from apps
                        wrapMode: Text.WordWrap
                        maximumLineCount: 4
                        elide: Text.ElideRight
                        color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize
                    }
                    Text {
                        textFormat: Text.PlainText
                        text: modelData.appName
                        visible: text !== ""
                        color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize - 2
                    }
                    // Buttons the app offers ("Update now", "Later"); clicking the card runs the default one.
                    Flow {
                        Layout.fillWidth: true
                        Layout.topMargin: 4
                        spacing: 6
                        visible: btns.count > 0
                        Repeater {
                            id: btns
                            model: modelData.actions.filter(a => a.identifier !== "default")
                            SettingsButton {
                                required property var modelData
                                implicitHeight: 28
                                label: modelData.text
                                onClicked: modelData.invoke()
                            }
                        }
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    z: -1   // under the action buttons
                    // Click: run the default action if there is one, then close.
                    onClicked: {
                        const def = modelData.actions.find(a => a.identifier === "default")
                        if (def) def.invoke(); else modelData.dismiss()
                    }
                }
            }
        }
    }
}
