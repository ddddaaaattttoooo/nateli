import QtQuick

// Nateli splash for KDE Plasma (shown after login): white logo on black, a thin line fills as Plasma starts.
// ksplash sets `stage` from 1 to 6 while the desktop loads.
Rectangle {
    id: root
    color: "#000000"
    property int stage

    Image {
        id: logo
        anchors.centerIn: parent
        source: "images/nateli-logo.png"
        width: 112; height: 112
        sourceSize.width: 224; sourceSize.height: 224
        opacity: root.stage >= 1 ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
    }

    Rectangle {
        anchors { top: logo.bottom; topMargin: 40; horizontalCenter: parent.horizontalCenter }
        width: 160; height: 2; radius: 1
        color: "#333333"
        Rectangle {
            height: parent.height; radius: 1
            color: "#ffffff"
            width: parent.width * Math.min(root.stage, 6) / 6
            Behavior on width { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
        }
    }
}
