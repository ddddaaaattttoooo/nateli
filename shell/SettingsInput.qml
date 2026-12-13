import QtQuick
import QtQuick.Layouts
import Quickshell.Io

// Keyboard and mouse: layouts, key repeat, touchpad tap and natural scrolling, pointer speed (nateli-look).
SettingsPage {
    id: page
    title: "Keyboard and mouse"
    property var v: ({})
    function get() { read.running = true }
    Process {
        id: read
        running: true
        command: ["nateli-look", "get"]
        stdout: StdioCollector {
            onStreamFinished: {
                const t = ({})
                for (const line of text.split("\n")) { const at = line.indexOf("="); if (at > 0) t[line.slice(0, at)] = line.slice(at + 1) }
                page.v = t
            }
        }
    }
    onMessageChanged: if (message === "") get()
    function set(key, value) { page.run(["nateli-look", "set", key, value]) }

    component Label: Text { Layout.preferredWidth: 130; color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
    component Heading: Text { Layout.topMargin: 10; color: Theme.fg; font.family: Theme.font; font.pixelSize: 15 }
    component Choice: RowLayout {
        id: ch
        property string name
        property string key
        property var options   // [{id, n}]
        spacing: 8
        Label { text: ch.name }
        Repeater {
            model: ch.options
            SettingsButton { required property var modelData; label: modelData.n; selected: page.v[ch.key] === modelData.id; onClicked: page.set(ch.key, modelData.id) }
        }
    }

    Heading { text: "Keyboard" }
    RowLayout {
        spacing: 8
        Label { text: "Layouts" }
        Rectangle {
            implicitWidth: 180; implicitHeight: 34; radius: 4 * Theme.round
            color: Theme.bg; border.color: Theme.border
            TextInput {
                id: layouts
                anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                verticalAlignment: TextInput.AlignVCenter
                text: page.v.layout ?? "us"
                color: Theme.fg; font.family: Theme.font; font.pixelSize: Theme.fontSize
                validator: RegularExpressionValidator { regularExpression: /[a-z]{2,3}(,[a-z]{2,3}){0,3}/ }
                onAccepted: page.set("layout", text)
            }
        }
        SettingsButton { label: "Apply"; selected: true; enabled: layouts.acceptableInput; onClicked: page.set("layout", layouts.text) }
    }
    Text {
        Layout.fillWidth: true; wrapMode: Text.Wrap
        text: "Codes separated by commas, like us,ge (English and Georgian) or us,de,ru. With more than one, Alt+Shift switches between them."
        color: Theme.dim; font.family: Theme.font; font.pixelSize: 11
    }
    Choice {
        name: "Key repeat"; key: "repeat"
        options: [{id: "25 600", n: "Slow"}, {id: "40 400", n: "Normal"}, {id: "50 300", n: "Fast"}, {id: "70 200", n: "Fastest"}]
    }

    Heading { text: "Touchpad" }
    Choice { name: "Tap to click"; key: "tap"; options: [{id: "on", n: "On"}, {id: "off", n: "Off"}] }
    Choice { name: "Natural scrolling"; key: "natural"; options: [{id: "on", n: "On (like a phone)"}, {id: "off", n: "Off"}] }

    Heading { text: "Pointer" }
    Choice {
        name: "Speed"; key: "speed"
        options: [{id: "-0.5", n: "Slow"}, {id: "0", n: "Normal"}, {id: "0.3", n: "Fast"}, {id: "0.6", n: "Faster"}]
    }
    Choice { name: "Mouse acceleration"; key: "accel"; options: [{id: "on", n: "On"}, {id: "off", n: "Off (flat, for shooters)"}] }
    Text {
        Layout.fillWidth: true; wrapMode: Text.Wrap
        text: "Speed: touchpad and mouse together. Acceleration: mouse only. On driftwm, both are set in its own config."
        color: Theme.dim; font.family: Theme.font; font.pixelSize: 11
    }
    Item { Layout.fillHeight: true }
}
