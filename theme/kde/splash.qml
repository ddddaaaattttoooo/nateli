import QtQuick

// Nateli splash for KDE Plasma (shown after login): the eclipse in the middle of the screen with the
// Nateli logo inside the ring, and a thin line under it that fills as Plasma starts. ksplash sets `stage` from 1 to 6.
Rectangle {
    id: root
    color: "#000000"
    property int stage

    Image {
        id: eclipse
        // Shifted so the ring sits in the middle of the screen (the wallpaper's edges are black anyway).
        width: 1920 * root.scale; height: 1200 * root.scale
        x: root.width / 2 - 1340 * root.scale; y: root.height / 2 - 560 * root.scale
        source: "file:///usr/share/backgrounds/nateli/nateli-eclipse.png"
        opacity: root.stage >= 1 ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 500; easing.type: Easing.OutCubic } }
    }

    // The 1920x1200 wallpaper's ring (center 1340,560) is moved to the middle of the screen.
    readonly property real scale: Math.max(width / 1920, height / 1200)
    readonly property real ringX: width / 2
    readonly property real ringY: height / 2
    readonly property real ringSize: 500 * scale

    Image {
        id: logo
        x: root.ringX - width / 2; y: root.ringY - height / 2 - root.ringSize * 0.06
        source: "images/nateli-logo.png"
        width: root.ringSize * 0.32; height: width
        sourceSize.width: 256; sourceSize.height: 256
        opacity: root.stage >= 2 ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
    }

    Rectangle {
        x: root.ringX - width / 2; y: logo.y + logo.height + root.ringSize * 0.1
        width: root.ringSize * 0.36; height: 2; radius: 1
        color: "#333333"
        Rectangle {
            height: parent.height; radius: 1
            color: "#ffffff"
            width: parent.width * Math.min(root.stage, 6) / 6
            Behavior on width { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
        }
    }
}
