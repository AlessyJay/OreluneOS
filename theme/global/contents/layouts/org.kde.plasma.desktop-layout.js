// The desktop of a new user: a slim bar on top with the menus, status and clock, and a dock with the apps below

const bar = new Panel;
bar.location = "top";
bar.floating = false;
bar.lengthMode = "fill";
bar.opacity = "translucent";
bar.height = 2 * gridUnit;

bar.addWidget("org.orelune.system");
bar.addWidget("org.kde.plasma.appmenu");
bar.addWidget("org.kde.plasma.panelspacer");

// Languages written with the help of a typing panel, the same ones as in KDE's own layout
if (["as", "bn", "bo", "brx", "doi", "gu", "hi", "ja", "kn", "ko", "kok", "ks", "lep", "mai", "ml", "mni", "mr", "ne", "or", "pa", "sa", "sat", "sd",
     "si", "ta", "te", "th", "ur", "vi", "zh_CN", "zh_TW"].includes(languageId)) {
    bar.addWidget("org.kde.plasma.kimpanel");
}

// What the Control Centre shows, and screens and typing panels, which System Settings has, stay out of the tray
const elsewhere = ["org.kde.plasma.networkmanagement", "org.kde.plasma.volume", "org.kde.plasma.bluetooth", "org.kde.plasma.brightness", "org.kde.plasma.battery",
    "org.kde.kscreen", "org.kde.plasma.manage-inputmethod"];
const tray = bar.addWidget("org.kde.plasma.systemtray");
tray.currentConfigGroup = ["General"];
const shown = String(tray.readConfig("extraItems", "")).split(",").filter(one => one && !elsewhere.includes(one));
if (shown.length) tray.writeConfig("extraItems", shown);
else tray.writeConfig("knownItems", elsewhere); // not filled in yet: it takes these for ones that were switched off, and adds all others
tray.writeConfig("hiddenItems", ["org.kde.plasma.clipboard"]);
bar.addWidget("org.orelune.control");

const clock = bar.addWidget("org.kde.plasma.digitalclock");
clock.currentConfigGroup = ["Appearance"];
clock.writeConfig("dateDisplayFormat", "BesideTime");
clock.writeConfig("dateFormat", "custom");
clock.writeConfig("customDateFormat", ["ja", "zh_CN", "zh_TW"].includes(languageId) ? "M月d日(ddd)" : "ddd d MMM");
clock.writeConfig("autoFontAndSize", false);
clock.writeConfig("fontWeight", 500);
clock.writeConfig("fontSize", 10);

const dock = new Panel;
dock.location = "bottom";
dock.alignment = "center";
dock.floating = true;
dock.lengthMode = "fit";
dock.hiding = "dodgewindows";
dock.opacity = "translucent";
dock.height = Math.round(4.75 * gridUnit);

const apps = dock.addWidget("org.orelune.launcher");
apps.currentConfigGroup = ["Shortcuts"];
apps.writeConfig("global", "Alt+F1");
const tasks = dock.addWidget("org.kde.plasma.icontasks");
tasks.currentConfigGroup = ["General"];
tasks.writeConfig("launchers", ["preferred://filemanager", "preferred://browser", "applications:org.orelune.store.desktop", "applications:org.kde.gwenview.desktop",
    "applications:org.kde.elisa.desktop", "applications:libreoffice-writer.desktop", "applications:systemsettings.desktop"]);
dock.addWidget("org.orelune.trash");
