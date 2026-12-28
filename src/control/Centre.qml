// The Control Centre's panel: switches and sliders, with a page behind those that have more to choose
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.bluezqt as BluezQt
import org.kde.kcmutils as KCM
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3
import org.kde.plasma.plasmoid
import org.kde.plasma.private.sessions as Sessions

Item {
    id: panel

    required property var centre
    readonly property int gap: Kirigami.Units.largeSpacing
    readonly property int unsafe: Plasmoid.protections.filter(one => !one.on).length

    function settings(module) { if (module === "store") Plasmoid.openUpdates(); else KCM.KCMLauncher.openSystemSettings(module); centre.expanded = false; }

    Layout.preferredWidth: Kirigami.Units.gridUnit * 21
    Layout.minimumWidth: Layout.preferredWidth
    Layout.maximumWidth: Layout.preferredWidth
    // Fixed for every page: a height that follows the content of the page goes round in circles with the layout
    Layout.preferredHeight: Math.max(home.implicitHeight, (stack.currentItem?.rows ?? 0) * Kirigami.Units.gridUnit) + gap * 2
    Layout.minimumHeight: Layout.preferredHeight
    Layout.maximumHeight: Layout.preferredHeight

    Connections {
        target: panel.centre
        function onExpandedChanged() {
            if (panel.centre.expanded) Plasmoid.checkProtections();
            else stack.pop(null, QQC2.StackView.Immediate);
        }
    }

    component Small: PC3.AbstractButton {
        id: small
        property string symbol
        Layout.preferredWidth: Kirigami.Units.gridUnit * 1.9
        Layout.preferredHeight: Layout.preferredWidth
        Accessible.name: text
        PC3.ToolTip.text: text
        PC3.ToolTip.visible: hovered
        PC3.ToolTip.delay: Kirigami.Units.toolTipDelay
        Keys.onReturnPressed: clicked()
        background: Rectangle { radius: width / 2; color: Qt.alpha(Kirigami.Theme.textColor, small.hovered ? .16 : .08); border { width: small.visualFocus ? 2 : 0; color: Kirigami.Theme.highlightColor } }
        contentItem: Item { Kirigami.Icon { anchors.centerIn: parent; width: Kirigami.Units.gridUnit; height: width; source: `orelune-${small.symbol}-symbolic` } }
    }

    QQC2.StackView {
        id: stack
        anchors { fill: parent; margins: panel.gap }
        clip: true
        focus: true
        initialItem: home

        component Slide: Transition {
            property real start: 0
            property real end: 0
            property real seen: 1
            ParallelAnimation {
                NumberAnimation { property: "x"; from: start * stack.width; to: end * stack.width; duration: Kirigami.Units.longDuration * 1.2; easing.type: Easing.OutCubic }
                NumberAnimation { property: "opacity"; from: 1 - seen; to: seen; duration: Kirigami.Units.longDuration; easing.type: Easing.OutCubic }
            }
        }
        pushEnter: Slide { start: .35 }
        pushExit: Slide { end: -.35; seen: 0 }
        popEnter: Slide { start: -.35 }
        popExit: Slide { end: .35; seen: 0 }
    }

    ColumnLayout {
        id: home
        spacing: panel.gap * 1.25

        GridLayout {
            Layout.fillWidth: true
            columns: 2
            uniformCellWidths: true
            columnSpacing: panel.gap
            rowSpacing: panel.gap

            Tile {
                symbol: panel.centre.hasWifi && panel.centre.networkSymbol === "wired" ? (on ? "wifi-3" : "wifi-off") : panel.centre.networkSymbol
                text: panel.centre.hasWifi ? "Wi-Fi" : panel.centre.tr("Network")
                status: panel.centre.hasWifi && !panel.centre.radios.wirelessEnabled ? panel.centre.tr("Off")
                      : panel.centre.wifiName || (!panel.centre.hasWifi && panel.centre.networkSymbol === "wired" ? panel.centre.tr("Connected") : panel.centre.tr("Not connected"))
                on: panel.centre.hasWifi ? panel.centre.radios.wirelessEnabled : panel.centre.networkSymbol === "wired"
                opens: true
                onToggle: panel.centre.hasWifi ? panel.centre.networkHandler.enableWireless(!on) : open()
                onOpen: stack.push(networkPage)
            }
            Tile {
                visible: panel.centre.hasBluetooth
                symbol: on ? "bluetooth" : "bluetooth-off"
                text: "Bluetooth"
                readonly property var connected: BluezQt.Manager.connectedDevices
                status: !on ? panel.centre.tr("Off") : connected.length ? connected[0].name : panel.centre.tr("On")
                on: panel.centre.bluetoothOn
                opens: true
                onToggle: panel.centre.setBluetooth(!on)
                onOpen: stack.push(bluetoothPage)
            }
            Tile {
                symbol: on ? "bell-off" : "bell"
                text: panel.centre.tr("Do Not Disturb")
                status: panel.centre.tr(on ? "On" : "Off")
                on: panel.centre.quiet
                onToggle: panel.centre.setQuiet(!on)
            }
            Tile {
                symbol: "nightlight"
                text: panel.centre.tr("Night Light")
                status: panel.centre.tr(on ? "On" : "Off")
                on: Plasmoid.nightLight
                onToggle: Plasmoid.nightLight = !on
            }
            Tile {
                symbol: Plasmoid.dark ? "moon-full" : "sun"
                text: panel.centre.tr("Appearance", "kcm_screenlocker")
                status: panel.centre.tr({ light: "Light", dark: "Dark", auto: "Automatic" }[Plasmoid.mode])
                on: Plasmoid.dark
                opens: true
                onToggle: Plasmoid.mode = Plasmoid.dark ? "light" : "dark"
                onOpen: stack.push(lookPage)
            }
            Tile {
                Layout.columnSpan: panel.centre.hasBluetooth ? 1 : 2
                symbol: panel.unsafe ? "shield-warning" : "shield"
                text: panel.centre.tr("Security")
                status: panel.unsafe ? panel.centre.tr("{} off").replace("{}", panel.unsafe) : panel.centre.tr("Everything is on")
                on: !panel.unsafe
                opens: true
                onToggle: open()
                onOpen: stack.push(shieldPage)
            }
        }

        Level {
            symbol: panel.centre.volumeSymbol
            enabled: !!panel.centre.speaker
            Accessible.name: panel.centre.tr("Volume")
            value: panel.centre.speaker?.muted ? 0 : panel.centre.volume
            onMoved: panel.centre.setVolume(value)
            onSymbolClicked: if (panel.centre.speaker) panel.centre.speaker.muted = !panel.centre.speaker.muted
        }
        Repeater {
            model: panel.centre.screens.displays
            delegate: Level {
                required property var model
                symbol: "sun"
                Accessible.name: panel.centre.tr("Brightness") + " " + model.label
                value: model.brightness / model.maxBrightness
                // Never fully dark: there would be no seeing the way back
                onMoved: panel.centre.screens.setBrightness(model.displayName, Math.round(Math.max(.02, value) * model.maxBrightness))
            }
        }

        Item { Layout.fillHeight: true }
        RowLayout {
            spacing: panel.gap
            PC3.Label {
                Layout.fillWidth: true
                elide: Text.ElideRight
                opacity: .7
                text: !panel.centre.battery.hasInternalBatteries ? ""
                    : `${panel.centre.battery.percent}% ` + (panel.centre.battery.pluggedIn ? panel.centre.tr("Plugged in") : "")
            }
            Sessions.SessionManagement { id: session }
            Small { symbol: "settings"; text: panel.centre.tr("System Settings", "systemsettings"); onClicked: panel.settings("") }
            Small { symbol: "lock"; text: panel.centre.tr("Lock"); visible: session.canLock; onClicked: { panel.centre.expanded = false; session.lock(); } }
            Small { symbol: "power"; text: panel.centre.tr("Shut Down"); visible: session.canShutdown; onClicked: { panel.centre.expanded = false; session.requestLogoutPrompt(); } }
        }
    }

    Component { id: networkPage; NetworkPage { centre: panel.centre; onSettings: module => panel.settings(module) } }
    Component { id: bluetoothPage; BluetoothPage { centre: panel.centre; onSettings: module => panel.settings(module) } }
    Component { id: lookPage; LookPage { centre: panel.centre; onSettings: module => panel.settings(module) } }
    Component { id: shieldPage; ShieldPage { centre: panel.centre; onSettings: module => panel.settings(module) } }
}
