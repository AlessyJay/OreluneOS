// What the top bar shows of the Control Centre: network, sound and battery. Scrolling changes the volume.
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3

MouseArea {
    id: bar

    required property var centre
    property bool wasOpen
    readonly property int size: Math.min(height, Math.round(Kirigami.Units.gridUnit * 1.05))

    Layout.minimumWidth: row.implicitWidth + Kirigami.Units.largeSpacing * 2
    Layout.preferredWidth: Layout.minimumWidth
    Layout.maximumWidth: Layout.minimumWidth
    Accessible.role: Accessible.Button
    Accessible.name: centre.toolTipMainText
    Accessible.onPressAction: centre.expanded = !centre.expanded
    onPressed: wasOpen = centre.expanded
    onClicked: centre.expanded = !wasOpen
    onWheel: wheel => centre.setVolume(centre.volume + (wheel.angleDelta.y > 0 ? .05 : -.05))

    component Symbol: Kirigami.Icon {
        property string symbol
        source: `orelune-${symbol}-symbolic`
        implicitWidth: bar.size
        implicitHeight: bar.size
    }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: Kirigami.Units.largeSpacing
        Symbol { symbol: bar.centre.networkSymbol }
        Symbol { symbol: bar.centre.volumeSymbol }
        RowLayout {
            visible: bar.centre.battery.hasInternalBatteries
            spacing: Kirigami.Units.smallSpacing
            PC3.Label { text: `${bar.centre.battery.percent}%`; font.features: { "tnum": 1 } }
            Item {
                implicitWidth: bar.size * 1.35
                implicitHeight: bar.size * .62
                Rectangle {
                    anchors { fill: parent; rightMargin: 3 }
                    radius: height * .32
                    color: "transparent"
                    border { width: 1; color: Qt.alpha(Kirigami.Theme.textColor, .55) }
                    Rectangle {
                        x: 2; y: 2; height: parent.height - 4; radius: parent.radius - 1.5
                        width: Math.max(2, (parent.width - 4) * bar.centre.battery.percent / 100)
                        color: bar.centre.battery.pluggedIn ? Kirigami.Theme.positiveTextColor : bar.centre.battery.percent <= 15 ? Kirigami.Theme.negativeTextColor : Kirigami.Theme.textColor
                    }
                }
                Rectangle { anchors { right: parent.right; verticalCenter: parent.verticalCenter } width: 2; height: parent.height * .4; radius: 1; color: Qt.alpha(Kirigami.Theme.textColor, .55) }
            }
        }
        Symbol { symbol: "settings" }
    }
}
