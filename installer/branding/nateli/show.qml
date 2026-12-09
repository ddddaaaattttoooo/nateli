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
        Text { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.locale().name.startsWith("ka") ? "ნათელი" : "Nateli Linux"; color: "#ffffff"; font.family: "Hack"; font.pixelSize: 34; font.bold: true }
        Text { anchors.horizontalCenter: parent.horizontalCenter; text: "იყოს ნათელი · Let there be light"; color: "#888888"; font.family: "Hack"; font.pixelSize: 16 }
        Text { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.locale().name.startsWith("ka") ? "ვაყენებთ მხოლოდ იმას, რაც აირჩიეთ. ეს რამდენიმე წუთს მიიღებს." : "Installing only what you picked. This takes a few minutes."; color: "#555555"; font.family: "Hack"; font.pixelSize: 13 }
    }
}
