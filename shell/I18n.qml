pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Shell texts in the system language (Settings > Language and input). i18n/<code>.json maps each
// English text to its translation; anything missing stays English. Add a language: copy ka.json,
// translate the right-hand sides, save it as i18n/<code>.json (code from LANG, like de for de_DE.UTF-8).
Singleton {
    readonly property string lang: (Quickshell.env("NATELI_LANG") || Quickshell.env("LC_ALL") || Quickshell.env("LC_MESSAGES")
                                    || Quickshell.env("LANG") || "en").split(/[_.@]/)[0]
    property var dict: ({})
    function t(s) { return dict[s] ?? s }
    // Capitals for small headings and dates; Georgian stays as written (most fonts lack Georgian capitals).
    function upper(s) { return /[\u10D0-\u10FF]/.test(s) ? s : s.toUpperCase() }
    function caps(s) { return upper(t(s)) }

    FileView {
        path: Qt.resolvedUrl("i18n/" + lang + ".json").toString().replace("file://", "")
        printErrors: false
        onLoaded: { try { dict = JSON.parse(text()) } catch (e) { dict = ({}) } }
    }
}
