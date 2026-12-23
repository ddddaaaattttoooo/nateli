import QtQuick
import QtQuick.Layouts

// One month, weeks starting Monday, today circled. Dashboard calendar and desktop calendar widget.
GridLayout {
    id: grid
    property date month: new Date()
    property date today: new Date()
    property color fg: Theme.fg
    property color dim: Theme.dim
    property color faint: Theme.border
    property color accent: Theme.accent
    property color onAccent: Theme.bg
    property int cell: 30
    columns: 7
    rowSpacing: 2; columnSpacing: 2
    Repeater {
        model: ["M", "T", "W", "T", "F", "S", "S"]
        Text { textFormat: Text.PlainText; required property var modelData; text: modelData; Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter
               font.family: Theme.font; font.pixelSize: 10; font.bold: true; color: grid.dim }
    }
    Repeater {
        // 6 weeks starting Monday on/before the 1st
        model: 42
        Rectangle {
            required property int index
            readonly property date first: new Date(grid.month.getFullYear(), grid.month.getMonth(), 1)
            readonly property date day: new Date(first.getFullYear(), first.getMonth(), 1 - (first.getDay() + 6) % 7 + index)
            readonly property bool today: day.toDateString() === grid.today.toDateString()
            readonly property bool inMonth: day.getMonth() === grid.month.getMonth()
            Layout.fillWidth: true
            implicitHeight: grid.cell
            radius: grid.cell / 2
            color: today ? grid.accent : "transparent"
            Text { textFormat: Text.PlainText; anchors.centerIn: parent; text: parent.day.getDate(); font.family: Theme.font; font.pixelSize: 11; font.bold: parent.today
                   color: parent.today ? grid.onAccent : !parent.inMonth ? grid.faint : parent.index % 7 > 4 ? grid.dim : grid.fg }
        }
    }
}
