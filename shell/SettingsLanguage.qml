import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

SettingsPage {
    id: page
    title: "Language and input"
    Text { text: "System language"; color: Theme.fg; font.family: Theme.font; font.pixelSize: 15 }
    RowLayout {
        TextField {
            id: locale
            Layout.preferredWidth: 230
            placeholderText: "ll_CC.UTF-8"
            color: Theme.fg
            placeholderTextColor: Theme.dim
            font.family: Theme.font
            background: Rectangle { color: Theme.bgAlt; border.color: Theme.border; radius: 4 }
        }
        SettingsButton { label: "Apply language"; onClicked: if (/^[a-z]{2,3}_[A-Z]{2}(@[a-z]+)?\.UTF-8$/.test(locale.text)) page.run(["nateli-ctl", "locale", locale.text]) }
    }
    Text { text: "The locale must be enabled in the installed glibc locales. Changes apply after logging out."; color: Theme.dim; wrapMode: Text.Wrap; Layout.fillWidth: true; font.family: Theme.font; font.pixelSize: Theme.fontSize }
    Text { text: "Input methods"; color: Theme.fg; font.family: Theme.font; font.pixelSize: 15; Layout.topMargin: 10 }
    Repeater {
        model: [{code:"zh", name:"Chinese"}, {code:"ja", name:"Japanese"}, {code:"ko", name:"Korean"}, {code:"vi", name:"Vietnamese"}, {code:"m17n", name:"Other languages (m17n)"}]
        RowLayout {
            required property var modelData
            Layout.fillWidth: true
            Text { Layout.fillWidth: true; text: parent.modelData.name; color: Theme.fg; font.family: Theme.font; font.pixelSize: Theme.fontSize }
            SettingsButton { label: "Add"; onClicked: page.run(["nateli-ctl", "inputmethod", "add", parent.modelData.code]) }
            SettingsButton { label: "Remove"; onClicked: page.run(["nateli-ctl", "inputmethod", "remove", parent.modelData.code]) }
        }
    }
}
