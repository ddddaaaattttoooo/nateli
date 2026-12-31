import QtQuick

// Shown while Nateli installs.
Rectangle {
    id: presentation
    color: "#000000"
    function onActivate() {}
    function onLeave() {}
    Column {
        anchors.centerIn: parent
        spacing: 14
        Image { anchors.horizontalCenter: parent.horizontalCenter; source: "wordmark.png"; width: 427; height: 110; sourceSize: Qt.size(854, 219); smooth: true }
        Text { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.locale().name.startsWith("ka") ? "ვაყენებთ მხოლოდ იმას, რაც აირჩიეთ. ეს რამდენიმე წუთს მიიღებს." : "Installing only what you picked. This takes a few minutes."; color: "#555555"; font.family: "Hack"; font.pixelSize: 13 }
    }
}
