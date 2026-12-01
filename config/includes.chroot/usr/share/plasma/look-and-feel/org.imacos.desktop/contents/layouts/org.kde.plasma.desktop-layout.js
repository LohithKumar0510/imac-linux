// iMacOS default layout for Plasma 5.27: menu bar on top, dock at the bottom.
var plasma = getApiVersion(1);

// ---- menu bar ----
var bar = new plasma.Panel;
bar.location = "top";
bar.height = Math.round(gridUnit * 1.6);

var launcher = bar.addWidget("org.kde.plasma.kickoff");
launcher.currentConfigGroup = ["General"];
launcher.writeConfig("icon", "start-here");

bar.addWidget("org.kde.plasma.appmenu");
bar.addWidget("org.kde.plasma.panelspacer");
bar.addWidget("org.kde.plasma.systemtray");

var clock = bar.addWidget("org.kde.plasma.digitalclock");
clock.currentConfigGroup = ["Appearance"];
clock.writeConfig("showDate", true);
clock.writeConfig("dateDisplayOnSide", true);
clock.writeConfig("dateFormat", "custom");
clock.writeConfig("customDateFormat", "ddd d MMM");

// ---- dock ----
var dock = new plasma.Panel;
dock.location = "bottom";
dock.height = Math.round(gridUnit * 3.2);
dock.alignment = "center";
// Shrink-to-fit: the panel sizes itself to its icons between these bounds.
dock.minimumLength = gridUnit * 10;
dock.maximumLength = gridUnit * 70;
dock.hiding = "windowsbelow";
// Honoured where the scripting API exposes them, ignored otherwise.
dock.lengthMode = "fit";
dock.floating = true;

// Launchpad: full-screen application grid
var launchpad = dock.addWidget("org.kde.plasma.kickerdash");
launchpad.currentConfigGroup = ["General"];
launchpad.writeConfig("icon", "view-app-grid");

var tasks = dock.addWidget("org.kde.plasma.icontasks");
tasks.currentConfigGroup = ["General"];
tasks.writeConfig("launchers", [
    "applications:org.kde.dolphin.desktop",
    "applications:firefox-esr.desktop",
    "applications:libreoffice-writer.desktop",
    "applications:libreoffice-calc.desktop",
    "applications:org.kde.elisa.desktop",
    "applications:org.kde.gwenview.desktop",
    "applications:org.kde.krita.desktop",
    "applications:org.kde.konsole.desktop",
    "applications:org.kde.discover.desktop",
    "applications:systemsettings.desktop"
]);
tasks.writeConfig("indicateAudioStreams", true);
tasks.writeConfig("fill", false);
tasks.writeConfig("iconSpacing", 2);

dock.addWidget("org.kde.plasma.trash");

// ---- wallpaper on every screen ----
var all = desktops();
for (var i = 0; i < all.length; i++) {
    all[i].wallpaperPlugin = "org.kde.image";
    all[i].currentConfigGroup = ["Wallpaper", "org.kde.image", "General"];
    all[i].writeConfig("Image", "/usr/share/wallpapers/WhiteSur-light");
}
