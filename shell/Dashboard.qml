import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris

// Dashboard (top centre), as tiles: clock, now playing, calendar, system rings, notification history.
// Everything here only runs while it is open.
Overlay {
    id: dash
    onDismissed: ShellState.dashboardOpen = false

    SystemClock { id: clock; precision: SystemClock.Seconds }

    SysInfo { id: sys }


    // --- calendar month shown ---
    property date month: new Date()

    readonly property string greeting: {
        const h = clock.date.getHours()
        return (h < 5 ? I18n.t("Good night") : h < 12 ? I18n.t("Good morning") : h < 18 ? I18n.t("Good afternoon") : I18n.t("Good evening"))
    }

    // Tile: one rounded block of the dashboard.
    component Box: Rectangle {
        default property alias content: inner.data
        property int pad: 16
        Layout.fillWidth: true
        implicitHeight: inner.implicitHeight + pad * 2
        radius: 18 * Theme.round
        color: Theme.bgAlt
        ColumnLayout { id: inner; anchors { fill: parent; margins: parent.pad } spacing: 8 }
    }

    Card {
        anchors {
            top: ShellState.barVertical || ShellState.panelBottom ? undefined : parent.top
            bottom: ShellState.panelBottom && !ShellState.barVertical ? parent.bottom : undefined
            verticalCenter: ShellState.barVertical ? parent.verticalCenter : undefined
            horizontalCenter: ShellState.barVertical ? undefined : parent.horizontalCenter
            right: ShellState.barVertical && !ShellState.panelLeft ? parent.right : undefined
            left: ShellState.panelLeft ? parent.left : undefined
            topMargin: ShellState.edgeTop; bottomMargin: ShellState.edgeBottom
            rightMargin: ShellState.edgeRight; leftMargin: ShellState.edgeLeft
        }
        width: 780
        height: grid.implicitHeight + 28
        radius: 24 * Theme.round

        GridLayout {
            id: grid
            anchors { fill: parent; margins: 14 }
            columns: 2
            columnSpacing: 12; rowSpacing: 12

            // Clock
            Box {
                Layout.preferredWidth: 300; Layout.maximumWidth: 300
                Layout.fillHeight: true
                pad: 20
                Text { textFormat: Text.PlainText; text: dash.greeting + (Quickshell.env("USER") ? ", " + Quickshell.env("USER") : ""); font.family: Theme.font; font.pixelSize: 12; color: Theme.dim }
                Row {
                    spacing: 6
                    Text { textFormat: Text.PlainText; id: bigTime; text: ShellState.hours(clock.date) + Qt.formatTime(clock.date, ":mm"); font.family: Theme.font; font.pixelSize: 60; font.bold: true; color: Theme.fg }
                    Text { textFormat: Text.PlainText; anchors.baseline: bigTime.baseline; text: Qt.formatTime(clock.date, "ss") + (ShellState.clock12h ? " " + Qt.formatTime(clock.date, "AP") : ""); font.family: Theme.font; font.pixelSize: 16; color: Theme.dim }
                }
                Text { textFormat: Text.PlainText; text: I18n.upper(Qt.formatDate(clock.date, "dddd · d MMMM")); font.family: Theme.font; font.pixelSize: 10; font.letterSpacing: 2; color: Theme.dim }
            }

            // Now playing, or a quiet placeholder so the grid keeps its shape
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                implicitHeight: 150
                MediaCard { anchors.fill: parent; large: true }
                Box {
                    anchors.fill: parent
                    visible: Mpris.players.values.length === 0
                    Item { Layout.fillHeight: true }
                    Text { textFormat: Text.PlainText; Layout.alignment: Qt.AlignHCenter; text: "󰎊"; font.family: Theme.font; font.pixelSize: 26; color: Theme.border }
                    Text { textFormat: Text.PlainText; Layout.alignment: Qt.AlignHCenter; text: I18n.t("Nothing playing"); font.family: Theme.font; font.pixelSize: 11; color: Theme.dim }
                    Item { Layout.fillHeight: true }
                }
            }

            // Calendar
            Box {
                Layout.preferredWidth: 300; Layout.maximumWidth: 300
                Layout.fillHeight: true
                Layout.alignment: Qt.AlignTop
                RowLayout {
                    Layout.fillWidth: true
                    Layout.bottomMargin: 4
                    Text { textFormat: Text.PlainText; Layout.fillWidth: true; text: Qt.formatDate(dash.month, "MMMM yyyy")
                           font.family: Theme.font; font.pixelSize: 13; font.bold: true; color: Theme.fg
                           MouseArea { anchors.fill: parent; onClicked: dash.month = new Date() } }
                    Repeater {
                        model: [{ t: "‹", d: -1 }, { t: "›", d: 1 }]
                        Rectangle {
                            required property var modelData
                            implicitWidth: 24; implicitHeight: 24; radius: 12 * Theme.round
                            color: arrowMouse.containsMouse ? Theme.border : "transparent"
                            Text { textFormat: Text.PlainText; anchors.centerIn: parent; text: parent.modelData.t; font.pixelSize: 16; color: Theme.fg }
                            MouseArea { id: arrowMouse; anchors.fill: parent; hoverEnabled: true
                                        onClicked: dash.month = new Date(dash.month.getFullYear(), dash.month.getMonth() + parent.modelData.d, 1) }
                        }
                    }
                }
                MonthGrid { Layout.fillWidth: true; month: dash.month; today: clock.date }
            }

            // Right: system rings, notifications
            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignTop
                spacing: 12
                Box {
                    RowLayout {
                        Layout.fillWidth: true
                        Ring { label: I18n.t("CPU"); value: sys.cpu; detail: sys.temp >= 0 ? sys.temp + "°C" : " " }
                        Ring { label: I18n.t("Memory"); value: sys.ram; detail: sys.ramText }
                        Ring { label: I18n.t("Disk"); value: sys.disk; detail: sys.diskText }
                    }
                    Text { textFormat: Text.PlainText; Layout.alignment: Qt.AlignHCenter; Layout.topMargin: 4; text: I18n.t("󰔟  up ") + sys.uptime; font.family: Theme.font; font.pixelSize: 10; color: Theme.dim }
                }
                Box {
                    RowLayout {
                        Layout.fillWidth: true
                        Text { textFormat: Text.PlainText; text: I18n.t("Notifications"); font.family: Theme.font; font.pixelSize: 12; font.bold: true; color: Theme.fg; Layout.fillWidth: true }
                        Text { textFormat: Text.PlainText; visible: ShellState.history.count > 0; text: I18n.t("Clear all"); font.family: Theme.font; font.pixelSize: 10; color: Theme.dim
                               MouseArea { anchors { fill: parent; margins: -6 } onClicked: ShellState.history.clear() } }
                    }
                    Text { textFormat: Text.PlainText; visible: ShellState.history.count === 0; Layout.alignment: Qt.AlignHCenter; Layout.topMargin: 6; Layout.bottomMargin: 6
                           text: I18n.t("󰂚  All caught up"); font.family: Theme.font; font.pixelSize: 11; color: Theme.dim }
                    ListView {
                        Layout.fillWidth: true
                        Layout.preferredHeight: Math.min(contentHeight, 200)
                        visible: ShellState.history.count > 0
                        clip: true
                        spacing: 6
                        model: ShellState.history
                        delegate: Rectangle {
                            required property string app
                            required property string summary
                            required property string body
                            required property string time
                            width: ListView.view.width
                            implicitHeight: nt.implicitHeight + 16
                            radius: 12 * Theme.round
                            color: Theme.bg
                            ColumnLayout {
                                id: nt
                                anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 10 }
                                spacing: 2
                                RowLayout {
                                    Text { textFormat: Text.PlainText; text: summary; font.family: Theme.font; font.pixelSize: 11; font.bold: true; color: Theme.fg; elide: Text.ElideRight; Layout.fillWidth: true }
                                    Text { textFormat: Text.PlainText; text: time; font.family: Theme.font; font.pixelSize: 10; color: Theme.dim }
                                }
                                Text { textFormat: Text.PlainText; visible: body !== ""; text: body; font.family: Theme.font; font.pixelSize: 10; color: Theme.dim
                                       wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight; Layout.fillWidth: true }
                            }
                        }
                    }
                }
            }
        }
    }
}
