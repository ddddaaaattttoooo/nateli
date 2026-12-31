import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets

// Dock (opt-in, Settings > Bar and dock): pinned apps, then open windows of other apps.
// Click starts the app or brings its window forward; right-click pins or unpins.
PanelWindow {
    id: dock
    anchors.bottom: true
    implicitWidth: row.implicitWidth + 16
    implicitHeight: shown ? 58 : 3   // the gap below is part of it: a mouse at the very edge must stay on the dock, or it hides again
    color: "transparent"
    exclusiveZone: ShellState.dockAutohide ? 0 : implicitHeight
    readonly property bool shown: !ShellState.dockAutohide || hover.hovered || leaving.running
    HoverHandler { id: hover; onHoveredChanged: hovered ? leaving.stop() : leaving.start() }
    Timer { id: leaving; interval: 400 }

    readonly property var windows: ToplevelManager.toplevels.values
    // Pinned ids first, then apps that only have a window open.
    readonly property var apps: {
        const ids = ShellState.dockPinned.slice()
        for (const t of windows) {
            const e = DesktopEntries.heuristicLookup(t.appId)
            const id = e ? e.id : t.appId
            if (id && !ids.includes(id)) ids.push(id)
        }
        return ids
    }

    Rectangle {
        anchors { fill: parent; bottomMargin: 6 }
        visible: dock.shown
        radius: 14 * Theme.round
        color: Theme.bg
        border.color: Theme.border
        RowLayout {
            id: row
            anchors.centerIn: parent
            spacing: 6
            Repeater {
                model: dock.apps
                Item {
                    id: app
                    required property string modelData
                    readonly property var entry: DesktopEntries.applications.values.length ? DesktopEntries.byId(modelData) ?? DesktopEntries.heuristicLookup(modelData) : null   // again once the app list has loaded
                    readonly property var win: dock.windows.find(t => t.appId === modelData || DesktopEntries.heuristicLookup(t.appId)?.id === modelData) ?? null
                    readonly property bool pinned: ShellState.dockPinned.includes(modelData)
                    implicitWidth: 40; implicitHeight: 40
                    IconImage {
                        anchors.centerIn: parent
                        implicitSize: 32
                        source: Quickshell.iconPath(app.entry?.icon || app.modelData, "application-x-executable")
                    }
                    // Dot under apps with a window open; accent when focused.
                    Rectangle {
                        visible: app.win !== null
                        anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter }
                        width: app.win?.activated ? 12 : 4; height: 3; radius: 1.5
                        color: app.win?.activated ? Theme.accent : Theme.dim
                    }
                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: mouse => {
                            if (mouse.button === Qt.RightButton)
                                ShellState.dockPinned = app.pinned ? ShellState.dockPinned.filter(x => x !== app.modelData) : ShellState.dockPinned.concat([app.modelData])
                            else if (app.win) app.win.activate()
                            else app.entry?.execute()
                        }
                    }
                }
            }
            Text {
                textFormat: Text.PlainText
                visible: dock.apps.length === 0
                text: I18n.t("Pin apps in Settings > Bar and dock")
                color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize
            }
        }
    }
}
