// The Control Centre: network, sound, brightness, look and security, behind the status icons in the top bar.
import QtQuick
import QtQuick.Dialogs
import org.kde.bluezqt as BluezQt
import org.kde.notificationmanager as Notifications
import org.kde.plasma.networkmanagement as NM
import org.kde.plasma.plasmoid
import org.kde.plasma.private.battery as Battery
import org.kde.plasma.private.brightnesscontrolplugin as Brightness
import org.kde.plasma.private.volume as Volume

PlasmoidItem {
    id: root

    // Our own translations in po/ first, then KDE's
    function tr(text, domain = "orelune", context = "") {
        const own = i18nd("orelune", text);
        return own !== text || domain === "orelune" ? own : context ? i18ndc(domain, context, text) : i18nd(domain, text);
    }

    // --- Network
    readonly property alias radios: radios
    readonly property string wifiName: wireless.wifiSSID
    readonly property alias networkHandler: networkHandler
    readonly property bool hasWifi: devices.wirelessDeviceAvailable && radios.wirelessHwEnabled
    readonly property bool hasBluetooth: BluezQt.Manager.adapters.length > 0 || BluezQt.Manager.bluetoothBlocked
    readonly property bool bluetoothOn: BluezQt.Manager.bluetoothOperational
    readonly property string networkSymbol: {
        const name = networkIcon.connectionIcon, signal = name.match(/wireless-connected-(\d+)/);
        if (signal) return "wifi-" + Math.min(3, Math.round(signal[1] / 30));
        if (name === "network-wired-activated") return "wired";
        return hasWifi ? (radios.wirelessEnabled ? "wifi-0" : "wifi-off") : "offline";
    }
    NM.NetworkStatus { id: network }
    NM.WirelessStatus { id: wireless }
    NM.EnabledConnections { id: radios }
    NM.AvailableDevices { id: devices }
    NM.ConnectionIcon { id: networkIcon; connectivity: network.connectivity }
    NM.Handler { id: networkHandler }

    function setBluetooth(on) {
        BluezQt.Manager.bluetoothBlocked = !on;
        BluezQt.Manager.adapters.forEach(adapter => adapter.powered = on);
    }

    // --- Sound
    readonly property var speaker: Volume.PreferredDevice.sink
    readonly property real volume: speaker ? speaker.volume / Volume.PulseAudio.NormalVolume : 0
    readonly property string volumeSymbol: !speaker || speaker.muted || volume === 0 ? "volume-off" : volume < .34 ? "volume-0" : volume < .67 ? "volume-1" : "volume-2"
    function setVolume(level) {
        if (!speaker) return;
        speaker.muted = level === 0;
        speaker.volume = Math.round(Math.max(0, Math.min(1, level)) * Volume.PulseAudio.NormalVolume);
    }

    // --- Screen, battery, quiet
    readonly property alias screens: screens
    readonly property alias battery: battery
    Brightness.ScreenBrightnessControl { id: screens; isSilent: true }
    Battery.BatteryControlModel { id: battery }

    Notifications.Settings { id: notifications }
    property bool quiet: false
    function readQuiet() { quiet = notifications.notificationsInhibitedUntil > new Date(); }
    Connections {
        target: notifications
        function onSettingsChanged() { root.readQuiet(); }
    }
    Component.onCompleted: readQuiet()
    function setQuiet(on) {
        const until = new Date();
        if (on) until.setFullYear(until.getFullYear() + 1);
        notifications.notificationsInhibitedUntil = on ? until : undefined;
        notifications.save();
        readQuiet();
    }

    // Outside the popup: opening them takes the focus, which closes it
    function pickColour() { colourDialog.selectedColor = Plasmoid.accent; colourDialog.open(); expanded = false; }
    function pickPicture() { pictureDialog.open(); expanded = false; }
    ColorDialog {
        id: colourDialog
        title: root.tr("Accent color", "kcm_colors")
        onAccepted: Plasmoid.accent = selectedColor
    }
    FileDialog {
        id: pictureDialog
        title: root.tr("Wallpaper", "libplasma6")
        nameFilters: ["*.jpg *.jpeg *.png *.webp *.avif *.jxl *.heic *.svg"]
        onAccepted: Plasmoid.setWallpaper(decodeURIComponent(selectedFile.toString().replace(/^file:\/\//, "")))
    }

    Plasmoid.icon: "orelune-settings-symbolic"
    toolTipMainText: tr("Control Center")
    toolTipSubText: ""
    preferredRepresentation: compactRepresentation
    compactRepresentation: Status { centre: root }
    fullRepresentation: Centre { centre: root }
}
