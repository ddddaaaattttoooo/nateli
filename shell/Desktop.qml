pragma Singleton
import QtQuick
import Quickshell

// which desktop runs this shell; features a desktop lacks are hidden
Singleton {
    readonly property string name: {
        const d = (Quickshell.env("XDG_CURRENT_DESKTOP") || "").toLowerCase()
        for (const w of ["sway", "river", "niri", "driftwm", "i3"]) if (d.includes(w)) return w
        return d
    }
    readonly property var features: ({
        sway:    ["gaps", "outergaps", "border", "bordercolor", "tear", "gestures", "scroll"],
        river:   ["gaps", "border", "bordercolor"],
        niri:    ["gaps", "border", "bordercolor", "opacity", "scroll"],
        i3:      ["gaps", "outergaps", "border", "bordercolor", "gestures", "scroll"],
        driftwm: ["gaps", "outergaps", "border", "bordercolor"]
    })
    readonly property bool wm: ["sway", "river", "niri", "driftwm", "i3"].indexOf(name) >= 0
    function can(feature) { return (features[name] || []).indexOf(feature) >= 0 }
}
