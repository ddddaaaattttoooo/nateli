import QtQuick
import QtQuick.Layouts

// Icon + draggable bar (0..1). `moved(v)` fires while dragging or scrolling.
RowLayout {
    id: row
    property string icon
    property real value: 0
    signal moved(real v)
    spacing: 10

    Text { textFormat: Text.PlainText; text: row.icon; font.family: Theme.font; font.pixelSize: 16; color: Theme.fg; Layout.preferredWidth: 22 }
    Rectangle {
        id: track
        Layout.fillWidth: true
        implicitHeight: 10
        radius: 5 * Theme.round
        color: Theme.bgAlt
        Rectangle { width: Math.max(10, track.width * Math.min(1, row.value)); height: parent.height; radius: 5 * Theme.round; color: Theme.accent }
        MouseArea {
            anchors { fill: parent; topMargin: -8; bottomMargin: -8 }
            function set(x) { row.moved(Math.max(0, Math.min(1, x / track.width))) }
            onPressed: m => set(m.x)
            onPositionChanged: m => { if (pressed) set(m.x) }
            onWheel: w => row.moved(Math.max(0, Math.min(1, row.value + (w.angleDelta.y > 0 ? 0.05 : -0.05))))
        }
    }
    Text { textFormat: Text.PlainText; text: Math.round(row.value * 100) + "%"; font.family: Theme.font; font.pixelSize: 11; color: Theme.dim; Layout.preferredWidth: 38; horizontalAlignment: Text.AlignRight }
}
