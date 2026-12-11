import QtQuick
import QtQuick.Layouts
import Quickshell

// Bar and dock: which bar items show and in what order, auto-hide, screens, the dock, weather.
// Everything extra starts off; the defaults are the bar as it always was.
SettingsPage {
    id: page
    title: "Bar and dock"

    component Heading: Text { Layout.topMargin: 10; color: Theme.fg; font.family: Theme.font; font.pixelSize: 15 }
    component Label: Text { Layout.preferredWidth: 130; color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
    component Note: Text { Layout.fillWidth: true; wrapMode: Text.Wrap; color: Theme.dim; font.family: Theme.font; font.pixelSize: 11 }

    readonly property var names: ({ media: "Now playing", tray: "Tray icons", updates: "Updates", network: "Network", volume: "Volume",
                                    battery: "Battery", weather: "Weather", notifications: "Notifications", control: "Control center" })
    readonly property var off: Object.keys(names).filter(k => !ShellState.barRight.includes(k))
    function move(i, by): void {
        const l = ShellState.barRight.slice(); const t = l[i]; l[i] = l[i + by]; l[i + by] = t; ShellState.barRight = l
    }
    property var places: []
    function search(q): void {
        const r = new XMLHttpRequest()
        r.onreadystatechange = () => {
            if (r.readyState === XMLHttpRequest.DONE) page.places = r.status === 200 ? (JSON.parse(r.responseText).results ?? []) : []
        }
        r.open("GET", "https://geocoding-api.open-meteo.com/v1/search?count=5&name=" + encodeURIComponent(q))
        r.send()
    }

    Flickable {
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        contentHeight: col.implicitHeight
        boundsBehavior: Flickable.StopAtBounds
        ColumnLayout {
            id: col
            width: parent.width
            spacing: 8

            Heading { Layout.topMargin: 0; text: "Bar" }
            RowLayout {
                spacing: 8
                Label { text: "Left side" }
                SettingsButton { label: "Workspaces"; selected: ShellState.barWorkspaces; onClicked: ShellState.barWorkspaces = !ShellState.barWorkspaces }
                SettingsButton { label: "Window title"; selected: ShellState.barTitle; onClicked: ShellState.barTitle = !ShellState.barTitle }
            }
            RowLayout {
                spacing: 8
                Label { text: "Auto-hide" }
                SettingsButton { label: "Off"; selected: !ShellState.barAutohide; onClicked: ShellState.barAutohide = false }
                SettingsButton { label: "On"; selected: ShellState.barAutohide; onClicked: ShellState.barAutohide = true }
            }
            Note { text: "Auto-hide: the bar shows when the pointer touches its edge. Position and style are in Look." }
            RowLayout {
                visible: Quickshell.screens.length > 1
                spacing: 8
                Label { text: "Screens" }
                Repeater {
                    model: Quickshell.screens
                    SettingsButton {
                        required property var modelData
                        readonly property bool on: !ShellState.barOffScreens.includes(modelData.name)
                        label: modelData.name; selected: on
                        onClicked: ShellState.barOffScreens = on ? ShellState.barOffScreens.concat([modelData.name]) : ShellState.barOffScreens.filter(n => n !== modelData.name)
                    }
                }
            }

            Text { Layout.topMargin: 6; text: "Right side, in this order"; color: Theme.fg; font.family: Theme.font; font.pixelSize: Theme.fontSize }
            Repeater {
                model: ShellState.barRight
                RowLayout {
                    required property string modelData
                    required property int index
                    spacing: 6
                    Text { Layout.preferredWidth: 130; text: page.names[modelData] ?? modelData; color: Theme.fg; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                    SettingsButton { implicitWidth: 40; label: "↑"; enabled: index > 0; onClicked: page.move(index, -1) }
                    SettingsButton { implicitWidth: 40; label: "↓"; enabled: index < ShellState.barRight.length - 1; onClicked: page.move(index, 1) }
                    SettingsButton { label: "Remove"; onClicked: ShellState.barRight = ShellState.barRight.filter(x => x !== modelData) }
                }
            }
            Flow {
                Layout.fillWidth: true
                visible: page.off.length > 0
                spacing: 6
                Repeater {
                    model: page.off
                    SettingsButton { required property string modelData; label: "+ " + page.names[modelData]; onClicked: ShellState.barRight = ShellState.barRight.concat([modelData]) }
                }
            }

            Heading { text: "Weather" }
            Note { text: ShellState.weatherPlace === "" ? "Add Weather to the bar above, then pick a place. Only its coordinates are sent to open-meteo.com, every 30 minutes."
                                                       : "Showing " + ShellState.weatherPlace + ". Only its coordinates are sent to open-meteo.com, every 30 minutes." }
            RowLayout {
                spacing: 8
                Label { text: "Place" }
                Rectangle {
                    implicitWidth: 220; implicitHeight: 34; radius: 4 * Theme.round
                    color: Theme.bg; border.color: Theme.border
                    TextInput {
                        id: place
                        anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                        verticalAlignment: TextInput.AlignVCenter
                        color: Theme.fg; font.family: Theme.font; font.pixelSize: Theme.fontSize
                        onAccepted: if (text.trim()) page.search(text.trim())
                    }
                }
                SettingsButton { label: "Search"; enabled: place.text.trim() !== ""; onClicked: page.search(place.text.trim()) }
                SettingsButton { label: "°C"; selected: !ShellState.weatherFahrenheit; onClicked: ShellState.weatherFahrenheit = false }
                SettingsButton { label: "°F"; selected: ShellState.weatherFahrenheit; onClicked: ShellState.weatherFahrenheit = true }
            }
            Flow {
                Layout.fillWidth: true
                spacing: 6
                Repeater {
                    model: page.places
                    SettingsButton {
                        required property var modelData
                        label: [modelData.name, modelData.admin1, modelData.country].filter(x => x).join(", ")
                        onClicked: {
                            ShellState.weatherPlace = modelData.name + (modelData.country ? ", " + modelData.country : "")
                            ShellState.weatherLon = modelData.longitude
                            ShellState.weatherLat = modelData.latitude
                            page.places = []
                        }
                    }
                }
            }

            Heading { text: "Dock" }
            RowLayout {
                spacing: 8
                Label { text: "Dock" }
                SettingsButton { label: "Off"; selected: !ShellState.dock; onClicked: ShellState.dock = false }
                SettingsButton { label: "On"; selected: ShellState.dock; onClicked: ShellState.dock = true }
            }
            RowLayout {
                visible: ShellState.dock
                spacing: 8
                Label { text: "Auto-hide" }
                SettingsButton { label: "Off"; selected: !ShellState.dockAutohide; onClicked: ShellState.dockAutohide = false }
                SettingsButton { label: "On"; selected: ShellState.dockAutohide; onClicked: ShellState.dockAutohide = true }
            }
            Note { visible: ShellState.dock; text: "At the bottom of the screen: pinned apps and open windows. Right-click an app in the dock to pin or unpin it. Pin apps:" }
            Flow {
                visible: ShellState.dock
                Layout.fillWidth: true
                spacing: 6
                Repeater {
                    model: DesktopEntries.applications.values.filter(e => !e.noDisplay).sort((a, b) => a.name.localeCompare(b.name))
                    SettingsButton {
                        required property var modelData
                        readonly property bool pinned: ShellState.dockPinned.includes(modelData.id)
                        label: modelData.name; selected: pinned
                        onClicked: ShellState.dockPinned = pinned ? ShellState.dockPinned.filter(x => x !== modelData.id) : ShellState.dockPinned.concat([modelData.id])
                    }
                }
            }
        }
    }
}
