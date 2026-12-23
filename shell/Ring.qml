import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes

// Ring gauge: value 0..1, percent in the middle, label and detail under it.
ColumnLayout {
    id: ring
    property real value
    property string label
    property string detail
    property color fg: Theme.fg
    property color dim: Theme.dim
    property color track: Theme.border
    property color accent: Theme.accent
    spacing: 6
    Layout.fillWidth: true
    Layout.preferredWidth: 1   // equal columns
    Layout.maximumWidth: 100000   // a layout caps itself at its children's size otherwise
    Item {
        Layout.alignment: Qt.AlignHCenter
        implicitWidth: 74; implicitHeight: 74
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: ring.track; strokeWidth: 6; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                PathAngleArc { centerX: 37; centerY: 37; radiusX: 32; radiusY: 32; startAngle: 0; sweepAngle: 360 }
            }
            ShapePath {
                strokeColor: ring.value > 0.9 ? Theme.red : ring.accent; strokeWidth: 6; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                PathAngleArc { centerX: 37; centerY: 37; radiusX: 32; radiusY: 32; startAngle: -90
                               sweepAngle: 360 * Math.min(1, Math.max(0.005, ring.value)) }
            }
        }
        Text { textFormat: Text.PlainText; anchors.centerIn: parent; text: Math.round(ring.value * 100) + "%"; font.family: Theme.font; font.pixelSize: 15; font.bold: true; color: ring.fg }
    }
    Text { textFormat: Text.PlainText; Layout.alignment: Qt.AlignHCenter; text: ring.label; font.family: Theme.font; font.pixelSize: 11; font.bold: true; color: ring.fg }
    Text { textFormat: Text.PlainText; Layout.alignment: Qt.AlignHCenter; text: ring.detail; font.family: Theme.font; font.pixelSize: 9; color: ring.dim }
}
