import QtQuick
import QtQuick.Layouts
import Quickshell

// Bar and dock: which bar items show and in what order, auto-hide, screens, the dock, weather.
// Everything extra starts off; the defaults are the bar as it always was.
SettingsPage {
    id: page
    resetPage: "bar"
    title: I18n.t("Bar and dock")

    component Heading: Text { textFormat: Text.PlainText; Layout.topMargin: 10; color: Theme.fg; font.family: Theme.font; font.pixelSize: 15 }
    component Label: Text { textFormat: Text.PlainText; Layout.preferredWidth: 130; color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
    component Note: Text { textFormat: Text.PlainText; Layout.fillWidth: true; wrapMode: Text.Wrap; color: Theme.dim; font.family: Theme.font; font.pixelSize: 11 }

    readonly property var names: ({ media: "Now playing", tray: "Tray icons", updates: "Updates", network: "Network", volume: "Volume",
                                    battery: "Battery", weather: "Weather", notifications: "Notifications", control: "Control center",
                                    cpu: "CPU", ram: "Memory", temp: "Temperature", disk: "Disk", power: "Power" })
    // Each item sits on one side of the bar: left (after workspaces and title), center (next to the clock) or right.
    readonly property var sides: [{ key: "barLeft", n: I18n.t("Left") }, { key: "barCenter", n: I18n.t("Center") }, { key: "barRight", n: I18n.t("Right") }]
    readonly property var off: Object.keys(names).filter(k => !ShellState.barLeft.includes(k) && !ShellState.barCenter.includes(k) && !ShellState.barRight.includes(k))
    function move(key, i, by): void {
        const l = ShellState[key].slice(); const t = l[i]; l[i] = l[i + by]; l[i + by] = t; ShellState[key] = l
    }
    function toSide(from, name, to): void {
        ShellState.together(() => {
            ShellState[from] = ShellState[from].filter(x => x !== name)
            ShellState[to] = ShellState[to].concat([name])
        })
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

            Heading { Layout.topMargin: 0; text: I18n.t("Bar") }
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Label { text: I18n.t("Left side") }
                Flow {
                    Layout.fillWidth: true
                    spacing: 8
                    SettingsButton { label: I18n.t("Workspaces"); selected: ShellState.barWorkspaces; onClicked: ShellState.barWorkspaces = !ShellState.barWorkspaces }
                    SettingsButton { label: I18n.t("Window title"); selected: ShellState.barTitle; onClicked: ShellState.barTitle = !ShellState.barTitle }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Label { text: I18n.t("Auto-hide") }
                Flow {
                    Layout.fillWidth: true
                    spacing: 8
                    SettingsButton { label: I18n.t("Off"); selected: !ShellState.barAutohide; onClicked: ShellState.barAutohide = false }
                    SettingsButton { label: I18n.t("On"); selected: ShellState.barAutohide; onClicked: ShellState.barAutohide = true }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Label { text: I18n.t("OLED care") }
                Flow {
                    Layout.fillWidth: true
                    spacing: 8
                    SettingsButton { label: I18n.t("Off"); selected: !ShellState.barOled; onClicked: ShellState.barOled = false }
                    SettingsButton { label: I18n.t("On"); selected: ShellState.barOled; onClicked: ShellState.barOled = true }
                }
            }
            Note { visible: ShellState.barOled; text: I18n.t("Black bar on dark themes, gray until you point at it. Everything on it keeps moving, and after a minute without mouse or keyboard the whole bar goes black, so nothing burns into the screen.") }
            Note { text: I18n.t("Auto-hide: the bar shows when the pointer touches its edge.") }
            Heading { text: I18n.t("Bar look") }
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Text { textFormat: Text.PlainText; Layout.preferredWidth: 130; elide: Text.ElideRight; text: I18n.t("Position"); color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                Flow {
                    Layout.fillWidth: true
                    spacing: 8
                    Repeater {
                        model: [{id: "top", n: I18n.t("Top")}, {id: "bottom", n: I18n.t("Bottom")}, {id: "left", n: I18n.t("Left")}, {id: "right", n: I18n.t("Right")}]
                        SettingsButton { required property var modelData; label: modelData.n; selected: ShellState.barPosition === modelData.id; onClicked: ShellState.barPosition = modelData.id }
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Text { textFormat: Text.PlainText; Layout.preferredWidth: 130; elide: Text.ElideRight; text: I18n.t("Style"); color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                Flow {
                    Layout.fillWidth: true
                    spacing: 8
                    Repeater {
                        model: [{id: "solid", n: I18n.t("Solid")}, {id: "floating", n: I18n.t("Floating")}, {id: "islands", n: I18n.t("Islands")}, {id: "clear", n: I18n.t("See-through")}]
                        SettingsButton { required property var modelData; label: modelData.n; selected: ShellState.barStyle === modelData.id; onClicked: ShellState.barStyle = modelData.id }
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Text { textFormat: Text.PlainText; Layout.preferredWidth: 130; elide: Text.ElideRight; text: I18n.t("Workspaces"); color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                Flow {
                    Layout.fillWidth: true
                    spacing: 8
                    Repeater {
                        model: [{id: "numbers", n: I18n.t("Numbers")}, {id: "dots", n: I18n.t("Dots")}, {id: "icons", n: I18n.t("App icons")}]
                        SettingsButton { required property var modelData; label: modelData.n; selected: ShellState.workspaceStyle === modelData.id; onClicked: ShellState.workspaceStyle = modelData.id }
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Text { textFormat: Text.PlainText; Layout.preferredWidth: 130; elide: Text.ElideRight; text: I18n.t("Size"); color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                Flow {
                    Layout.fillWidth: true
                    spacing: 8
                    Repeater {
                        model: [{v: 24, n: I18n.t("Small")}, {v: 28, n: I18n.t("Normal")}, {v: 34, n: I18n.t("Large")}]
                        SettingsButton { required property var modelData; label: modelData.n; selected: ShellState.barSize === modelData.v; onClicked: ShellState.barSize = modelData.v }
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Text { textFormat: Text.PlainText; Layout.preferredWidth: 130; elide: Text.ElideRight; text: I18n.t("Edge gap"); color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                Flow {
                    Layout.fillWidth: true
                    spacing: 8
                    Repeater {
                        model: [{v: 2, n: I18n.t("Small")}, {v: 6, n: I18n.t("Normal")}, {v: 12, n: I18n.t("Large")}]
                        SettingsButton { required property var modelData; label: modelData.n; selected: ShellState.barMargin === modelData.v; onClicked: ShellState.barMargin = modelData.v }
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Text { textFormat: Text.PlainText; Layout.preferredWidth: 130; elide: Text.ElideRight; text: I18n.t("Background"); color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                Flow {
                    Layout.fillWidth: true
                    spacing: 8
                    Repeater {
                        model: [{v: 1, n: I18n.t("Solid")}, {v: 0.85, n: "85%"}, {v: 0.7, n: "70%"}, {v: 0.5, n: "50%"}]
                        SettingsButton { required property var modelData; label: modelData.n; selected: ShellState.barOpacity === modelData.v; onClicked: ShellState.barOpacity = modelData.v }
                    }
                }
            }
            Text { textFormat: Text.PlainText; Layout.fillWidth: true; wrapMode: Text.Wrap; text: I18n.t("Edge gap is for Floating and Islands; Background is for every style except See-through."); color: Theme.dim; font.family: Theme.font; font.pixelSize: 10 }
            Text { textFormat: Text.PlainText; Layout.fillWidth: true; wrapMode: Text.Wrap; text: I18n.t("Super+B hides or shows the bar."); color: Theme.dim; font.family: Theme.font; font.pixelSize: 10 }
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Text { textFormat: Text.PlainText; Layout.preferredWidth: 130; elide: Text.ElideRight; text: I18n.t("Item pieces"); color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                Flow {
                    Layout.fillWidth: true
                    spacing: 8
                    Repeater {
                        model: [{v: false, n: I18n.t("Off")}, {v: true, n: I18n.t("On")}]
                        SettingsButton { required property var modelData; label: modelData.n; selected: ShellState.barPills === modelData.v; onClicked: ShellState.barPills = modelData.v }
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Text { textFormat: Text.PlainText; Layout.preferredWidth: 130; elide: Text.ElideRight; text: I18n.t("Spacing"); color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                Flow {
                    Layout.fillWidth: true
                    spacing: 8
                    Repeater {
                        model: [{v: 8, n: I18n.t("Tight")}, {v: 14, n: I18n.t("Normal")}, {v: 22, n: I18n.t("Wide")}]
                        SettingsButton { required property var modelData; label: modelData.n; selected: ShellState.barSpacing === modelData.v; onClicked: ShellState.barSpacing = modelData.v }
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Text { textFormat: Text.PlainText; Layout.preferredWidth: 130; elide: Text.ElideRight; text: I18n.t("Text size"); color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                Flow {
                    Layout.fillWidth: true
                    spacing: 8
                    Repeater {
                        model: [{v: 0.9, n: I18n.t("Small")}, {v: 1, n: I18n.t("Normal")}, {v: 1.15, n: I18n.t("Large")}]
                        SettingsButton { required property var modelData; label: modelData.n; selected: ShellState.barText === modelData.v; onClicked: ShellState.barText = modelData.v }
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Text { textFormat: Text.PlainText; Layout.preferredWidth: 130; elide: Text.ElideRight; text: I18n.t("Outline"); color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                Flow {
                    Layout.fillWidth: true
                    spacing: 8
                    Repeater {
                        model: [{v: true, n: I18n.t("On")}, {v: false, n: I18n.t("Off")}]
                        SettingsButton { required property var modelData; label: modelData.n; selected: ShellState.barBorder === modelData.v; onClicked: ShellState.barBorder = modelData.v }
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Text { textFormat: Text.PlainText; Layout.preferredWidth: 130; elide: Text.ElideRight; text: I18n.t("Logo"); color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                Flow {
                    Layout.fillWidth: true
                    spacing: 8
                    Repeater {
                        model: [{v: true, n: I18n.t("On")}, {v: false, n: I18n.t("Off")}]
                        SettingsButton { required property var modelData; label: modelData.n; selected: ShellState.barLogo === modelData.v; onClicked: ShellState.barLogo = modelData.v }
                    }
                }
            }
            Text { textFormat: Text.PlainText; Layout.fillWidth: true; wrapMode: Text.Wrap; text: I18n.t("Item pieces put each item on its own rounded piece. Outline is for Floating and Islands."); color: Theme.dim; font.family: Theme.font; font.pixelSize: 10 }

            RowLayout {
                Layout.fillWidth: true
                visible: Quickshell.screens.length > 1
                spacing: 8
                Label { text: I18n.t("Screens") }
                Flow {
                    Layout.fillWidth: true
                    spacing: 8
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
            }

            Repeater {
                model: page.sides
                ColumnLayout {
                    id: side
                    Layout.fillWidth: true
                    required property var modelData
                    readonly property string key: modelData.key
                    spacing: 6
                    Text {
                        textFormat: Text.PlainText
                        Layout.topMargin: 6
                        text: side.modelData.n + (ShellState[side.key].length === 0 ? "  " + I18n.t("(empty)") : "")
                        color: Theme.fg; font.family: Theme.font; font.pixelSize: Theme.fontSize
                    }
                    Repeater {
                        model: ShellState[side.key]
                        RowLayout {
                            id: entry
                            Layout.fillWidth: true
                            required property string modelData
                            required property int index
                            spacing: 6
                            Text { textFormat: Text.PlainText; Layout.preferredWidth: 130; text: I18n.t(page.names[modelData] ?? modelData); color: Theme.fg; font.family: Theme.font; font.pixelSize: Theme.fontSize }
                            Flow {
                                Layout.fillWidth: true
                                spacing: 6
                                SettingsButton { implicitWidth: 40; label: "↑"; enabled: index > 0; onClicked: page.move(side.key, index, -1) }
                                SettingsButton { implicitWidth: 40; label: "↓"; enabled: index < ShellState[side.key].length - 1; onClicked: page.move(side.key, index, 1) }
                                Repeater {
                                    model: page.sides.filter(o => o.key !== side.key)
                                    SettingsButton {
                                        required property var modelData
                                        label: "→ " + modelData.n
                                        onClicked: page.toSide(side.key, entry.modelData, modelData.key)
                                    }
                                }
                                SettingsButton { label: I18n.t("Remove"); onClicked: ShellState[side.key] = ShellState[side.key].filter(x => x !== modelData) }
                            }
                        }
                    }
                }
            }
            Flow {
                Layout.fillWidth: true
                visible: page.off.length > 0
                spacing: 6
                Repeater {
                    model: page.off
                    SettingsButton { required property string modelData; label: "+ " + I18n.t(page.names[modelData]); onClicked: ShellState.barRight = ShellState.barRight.concat([modelData]) }
                }
            }

            Heading { text: I18n.t("Weather") }
            Note { text: ShellState.weatherPlace === "" ? I18n.t("Add Weather to the bar above, then pick a place. Only its coordinates are sent to open-meteo.com, every 30 minutes.")
                                                       : ShellState.weatherPlace + ". " + I18n.t("Only its coordinates are sent to open-meteo.com, every 30 minutes.") }
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Label { text: I18n.t("Place") }
                Rectangle {
                    Layout.fillWidth: true; Layout.maximumWidth: 220; implicitWidth: 220; implicitHeight: 34; radius: 4 * Theme.round
                    color: Theme.bg; border.color: Theme.border
                    TextInput {
                        id: place
                        anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                        verticalAlignment: TextInput.AlignVCenter
                        color: Theme.fg; font.family: Theme.font; font.pixelSize: Theme.fontSize
                        onAccepted: if (text.trim()) page.search(text.trim())
                    }
                }
                SettingsButton { label: I18n.t("Search"); enabled: place.text.trim() !== ""; onClicked: page.search(place.text.trim()) }
            }
            RowLayout {
                spacing: 8
                Label { text: "" }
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
                            const p = modelData
                            ShellState.together(() => {
                                ShellState.weatherPlace = p.name + (p.country ? ", " + p.country : "")
                                ShellState.weatherLon = p.longitude
                                ShellState.weatherLat = p.latitude
                            })
                            page.places = []
                        }
                    }
                }
            }

            Heading { text: I18n.t("Dock") }
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Label { text: I18n.t("Dock") }
                Flow {
                    Layout.fillWidth: true
                    spacing: 8
                    SettingsButton { label: I18n.t("Off"); selected: !ShellState.dock; onClicked: ShellState.dock = false }
                    SettingsButton { label: I18n.t("On"); selected: ShellState.dock; onClicked: ShellState.dock = true }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                visible: ShellState.dock
                spacing: 8
                Label { text: I18n.t("Auto-hide") }
                Flow {
                    Layout.fillWidth: true
                    spacing: 8
                    SettingsButton { label: I18n.t("Off"); selected: !ShellState.dockAutohide; onClicked: ShellState.dockAutohide = false }
                    SettingsButton { label: I18n.t("On"); selected: ShellState.dockAutohide; onClicked: ShellState.dockAutohide = true }
                }
            }
            Note { visible: ShellState.dock; text: I18n.t("At the bottom of the screen: pinned apps and open windows. Right-click an app in the dock to pin or unpin it. Pin apps:") }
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
