import QtQuick
import QtQuick.Layouts
import Quickshell.Io

// Apps: search, install and remove Void and Flathub packages
SettingsPage {
    id: page
    title: I18n.t("Apps")

    property string query: ""
    property var results: []
    property var installed: []      // apps installed by hand
    property bool searching: false
    property bool loadingInstalled: false
    property string busy: ""
    property string error: ""

    readonly property bool emptyQuery: query.trim() === ""

    function parse(text) {
        const rows = []
        for (const line of text.split("\n")) {
            if (line.trim() === "") continue
            const f = line.split("\t")
            if (f.length < 5) continue
            rows.push({
                source: f[0],
                id: f[1],
                name: f[2],
                version: f[3],
                installed: f[4] === "1",
                summary: f.slice(5).join(" ")
            })
        }
        return rows
    }

    function search() {
        const words = query.trim()
        if (words === "") { error = ""; return }
        error = ""
        searching = true
        searcher.command = ["nateli-ctl", "apps", "search"].concat(words.split(/\s+/))
        searcher.running = true
    }

    function loadInstalled() {
        error = ""
        loadingInstalled = true
        installedProc.running = true
    }

    function change(app) {
        if (busy !== "") return
        busy = app.id
        error = ""
        changer.command = ["nateli-ctl", "apps", app.installed ? "remove" : "install", app.source, app.id]
        changer.running = true
    }

    function refresh() {
        if (emptyQuery) loadInstalled()
        else search()
    }

    Process {
        id: searcher
        stdout: StdioCollector { id: searchOut }
        stderr: StdioCollector { id: searchErr }
        onExited: exitCode => {
            page.searching = false
            if (exitCode === 0) page.results = page.parse(searchOut.text)
            else {
                page.results = []
                page.error = searchErr.text.trim() || I18n.t("Search failed.")
            }
        }
    }

    Process {
        id: installedProc
        command: ["nateli-ctl", "apps", "installed"]
        stdout: StdioCollector { id: installedOut }
        stderr: StdioCollector { id: installedErr }
        onExited: exitCode => {
            page.loadingInstalled = false
            if (exitCode === 0) page.installed = page.parse(installedOut.text)
            else page.error = installedErr.text.trim() || I18n.t("Could not load the installed apps.")
        }
    }

    Process {
        id: changer
        stderr: StdioCollector { id: changeErr }
        onExited: exitCode => {
            page.busy = ""
            if (exitCode !== 0) page.error = changeErr.text.trim() || I18n.t("Failed (exit code ") + exitCode + ")"
            page.refresh()
        }
    }

    Component.onCompleted: loadInstalled()

    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 34
            radius: 4 * Theme.round
            color: Theme.bgAlt
            border.color: box.activeFocus ? Theme.fg : Theme.border
            TextInput {
                id: box
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 10
                verticalAlignment: TextInput.AlignVCenter
                color: Theme.fg
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
                clip: true
                selectByMouse: true
                onTextChanged: {
                    page.query = text
                    if (text.trim() === "") {
                        page.results = []
                        page.error = ""
                        page.loadInstalled()
                    }
                }
                onAccepted: page.search()
            }
            Text {
                textFormat: Text.PlainText
                anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter }
                visible: box.text === "" && !box.activeFocus
                text: I18n.t("Search apps…")
                color: Theme.dim
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
            }
        }
        SettingsButton {
            label: page.searching ? I18n.t("Searching…") : I18n.t("Search")
            enabled: !page.searching && !page.emptyQuery
            onClicked: page.search()
        }
        SettingsButton {
            label: I18n.t("Refresh")
            enabled: page.busy === ""
            onClicked: page.refresh()
        }
    }

    Text {
        textFormat: Text.PlainText
        Layout.fillWidth: true
        wrapMode: Text.WordWrap
        visible: page.busy !== ""
        text: page.busy !== "" ? I18n.t("Working, this can take a minute…") : ""
        color: Theme.dim
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
    }

    Text {
        textFormat: Text.PlainText
        Layout.fillWidth: true
        wrapMode: Text.WordWrap
        visible: page.error !== ""
        text: page.error
        color: Theme.fg
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
    }

    Text {
        textFormat: Text.PlainText
        Layout.fillWidth: true
        wrapMode: Text.WordWrap
        visible: page.emptyQuery
        text: I18n.t("These are the apps you installed yourself. Type in the search box to find more.")
        color: Theme.dim
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
    }

    Text {
        textFormat: Text.PlainText
        Layout.fillWidth: true
        visible: !page.emptyQuery && !page.searching && page.results.length === 0 && page.error === ""
        text: I18n.t("No apps found.")
        color: Theme.dim
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
    }

    Flickable {
        Layout.fillWidth: true
        Layout.fillHeight: true
        contentHeight: list.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        ColumnLayout {
            id: list
            width: parent.width
            spacing: 0
            Repeater {
                model: page.emptyQuery ? page.installed : page.results
                Item {
                    id: row
                    required property var modelData
                    required property int index
                    readonly property bool working: page.busy === modelData.id
                    Layout.fillWidth: true
                    implicitHeight: 64
                    Rectangle { visible: row.index > 0; width: parent.width - 28; x: 14; height: 1; color: Theme.border }
                    ColumnLayout {
                        anchors { left: parent.left; leftMargin: 14; right: btn.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                        spacing: 3
                        RowLayout {
                            spacing: 8
                            Text {
                                textFormat: Text.PlainText
                                text: row.modelData.name
                                color: Theme.fg
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize
                                font.bold: true
                            }
                            Rectangle {
                                implicitWidth: tag.implicitWidth + 10
                                implicitHeight: 16
                                radius: 4 * Theme.round
                                color: Theme.bg
                                border.color: Theme.border
                                Text {
                                    textFormat: Text.PlainText
                                    id: tag
                                    anchors.centerIn: parent
                                    text: row.modelData.source === "flatpak" ? I18n.t("Flathub") : I18n.t("Void")
                                    color: Theme.dim
                                    font.family: Theme.font
                                    font.pixelSize: 9
                                }
                            }
                            Text {
                                textFormat: Text.PlainText
                                text: row.modelData.version
                                color: Theme.dim
                                font.family: Theme.font
                                font.pixelSize: 10
                            }
                        }
                        Text {
                            textFormat: Text.PlainText
                            Layout.fillWidth: true
                            text: row.modelData.summary
                            color: Theme.dim
                            font.family: Theme.font
                            font.pixelSize: 11
                            elide: Text.ElideRight
                        }
                    }
                    SettingsButton {
                        id: btn
                        anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
                        label: row.working ? (row.modelData.installed ? I18n.t("Removing…") : I18n.t("Installing…"))
                            : row.modelData.installed ? I18n.t("Remove") : I18n.t("Install")
                        selected: !row.modelData.installed
                        enabled: page.busy === ""
                        onClicked: page.change(row.modelData)
                    }
                }
            }
        }
    }
}
