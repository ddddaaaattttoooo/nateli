import QtQuick

Text {
    textFormat: Text.PlainText
    color: Theme.dim
    font.family: Theme.font
    font.pixelSize: Math.round(Theme.fontSize * ShellState.barText)
    verticalAlignment: Text.AlignVCenter
}
