// Nateli: Plasma's default panel, with the Nateli logo on the application launcher.
loadTemplate("org.kde.plasma.desktop.defaultPanel")
var all = panels()
for (var i = 0; i < all.length; i++) {
    var launchers = all[i].widgets("org.kde.plasma.kickoff")
    for (var j = 0; j < launchers.length; j++) {
        launchers[j].currentConfigGroup = ["General"]
        launchers[j].writeConfig("icon", "nateli-start")
    }
}
