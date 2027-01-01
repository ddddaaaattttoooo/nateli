import QtQuick
import Quickshell
import QtQuick.Layouts
import Quickshell.Io

// Keyboard and mouse: layouts, key repeat, touchpad, pointer speed
SettingsPage {
    id: page
    resetPage: "input"
    title: I18n.t("Keyboard and mouse")
    property var v: ({})
    readonly property string wm: (Quickshell.env("XDG_CURRENT_DESKTOP") || "").toLowerCase()
    readonly property bool sway: wm.includes("sway")
    readonly property bool niri: wm.includes("niri")
    readonly property bool river: wm.includes("river")
    readonly property bool i3: !Quickshell.env("WAYLAND_DISPLAY") && wm.includes("i3")
    readonly property bool gesturesAvailable: Desktop.can("gestures")
    readonly property bool scrollAvailable: Desktop.can("scroll")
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

    component Label: Text { textFormat: Text.PlainText; Layout.preferredWidth: 130; color: Theme.dim; font.family: Theme.font; font.pixelSize: Theme.fontSize }
    component Heading: Text { textFormat: Text.PlainText; Layout.topMargin: 10; color: Theme.fg; font.family: Theme.font; font.pixelSize: 15 }
    component Choice: RowLayout {
        Layout.fillWidth: true
        id: ch
        property string name
        property string key
        property var options   // [{id, n}]
        spacing: 8
        Label { text: ch.name }
        Flow {
            Layout.fillWidth: true
            spacing: 8
            Repeater {
                model: ch.options
                SettingsButton { required property var modelData; label: modelData.n; selected: page.v[ch.key] === modelData.id; onClicked: page.set(ch.key, modelData.id) }
            }
        }
    }

    Heading { text: I18n.t("Keyboard") }
    RowLayout {
        spacing: 8
        Label { text: I18n.t("Layouts") }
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
        SettingsButton { label: I18n.t("Apply"); selected: true; enabled: layouts.acceptableInput; onClicked: page.set("layout", layouts.text) }
    }
    Text {
        textFormat: Text.PlainText
        Layout.fillWidth: true; wrapMode: Text.Wrap
        text: I18n.t("Codes separated by commas, like us,ge (English and Georgian) or us,de,ru. With more than one, Alt+Shift switches between them.")
        color: Theme.dim; font.family: Theme.font; font.pixelSize: 11
    }
    Choice {
        name: I18n.t("Key repeat"); key: "repeat"
        options: [{id: "25 600", n: I18n.t("Slow")}, {id: "40 400", n: I18n.t("Normal")}, {id: "50 300", n: I18n.t("Fast")}, {id: "70 200", n: I18n.t("Fastest")}]
    }

    Heading { text: I18n.t("Windows") }
    Choice { name: I18n.t("Active window"); key: "focus"; options: [{id: "hover", n: I18n.t("Under the mouse")}, {id: "click", n: I18n.t("Click")}] }

    Heading { text: I18n.t("Touchpad") }
    Choice { name: I18n.t("Tap to click"); key: "tap"; options: [{id: "on", n: I18n.t("On")}, {id: "off", n: I18n.t("Off")}] }
    Choice { name: I18n.t("Natural scrolling"); key: "natural"; options: [{id: "on", n: I18n.t("On (like a phone)")}, {id: "off", n: I18n.t("Off")}] }
    Choice { visible: page.gesturesAvailable; name: I18n.t("Touchpad gestures"); key: "gestures"; options: [{id: "on", n: I18n.t("On")}, {id: "off", n: I18n.t("Off")}] }

    Heading { text: I18n.t("Pointer speed") }
    Choice {
        name: I18n.t("Touchpad"); key: "touchpad_speed"
        options: [{id: "-0.5", n: I18n.t("Slow")}, {id: "0", n: I18n.t("Normal")}, {id: "0.3", n: I18n.t("Fast")}, {id: "0.6", n: I18n.t("Faster")}]
    }
    Choice {
        name: I18n.t("Mouse"); key: "mouse_speed"
        options: [{id: "-0.5", n: I18n.t("Slow")}, {id: "0", n: I18n.t("Normal")}, {id: "0.3", n: I18n.t("Fast")}, {id: "0.6", n: I18n.t("Faster")}]
    }
    Choice { name: I18n.t("Mouse acceleration"); key: "accel"; options: [{id: "on", n: I18n.t("On")}, {id: "off", n: I18n.t("Off (flat, for shooters)")}] }
    Choice {
        visible: page.scrollAvailable
        name: I18n.t("Scroll speed"); key: "scroll_speed"
        options: [{id: "0.5", n: I18n.t("Slow")}, {id: "0.75", n: I18n.t("Slower")}, {id: "1", n: I18n.t("Normal")}, {id: "1.25", n: I18n.t("Faster")}, {id: "1.5", n: I18n.t("Fast")}, {id: "2", n: I18n.t("Fastest")}]
    }
    Text {
        textFormat: Text.PlainText
        Layout.fillWidth: true; wrapMode: Text.Wrap
        text: I18n.t("Touchpad and mouse speed are separate. Scroll speed changes both scrolling devices.")
        color: Theme.dim; font.family: Theme.font; font.pixelSize: 11
    }
    Text {
        textFormat: Text.PlainText
        Layout.fillWidth: true; wrapMode: Text.Wrap
        text: I18n.t("Niri gestures are always on. River and driftwm do not expose this control.")
        color: Theme.dim; font.family: Theme.font; font.pixelSize: 11
    }
    Item { Layout.fillHeight: true }
}
