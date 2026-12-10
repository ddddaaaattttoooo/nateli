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
// Eclipse wallpaper on every desktop (Plasma 6 ignores the [Wallpaper] default in the look-and-feel package).
var desks = desktops()
for (var k = 0; k < desks.length; k++) {
    desks[k].wallpaperPlugin = "org.kde.image"
    desks[k].currentConfigGroup = ["Wallpaper", "org.kde.image", "General"]
    desks[k].writeConfig("Image", "file:///usr/share/backgrounds/nateli/nateli-eclipse.png")
}
