// A filter: on or off, or one that was understood from the search and can be taken off
import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

QQC2.AbstractButton {
    id: chip

    property string symbol
    property bool removable
    property bool opens
    property bool on
    readonly property color ink: on ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor

    implicitHeight: Math.round(Kirigami.Units.gridUnit * 1.6)
    leftPadding: Math.round(height * .42)
    rightPadding: leftPadding
    implicitWidth: contentItem.implicitWidth + leftPadding + rightPadding
    focusPolicy: Qt.StrongFocus
    Accessible.role: removable || opens ? Accessible.Button : Accessible.CheckBox
    Accessible.name: removable ? i18nd("orelune", "Remove the filter: %1", text) : text
    Accessible.checked: on
    Keys.onReturnPressed: clicked()

    background: Rectangle {
        radius: height / 2
        color: chip.on ? (chip.hovered ? Qt.lighter(Kirigami.Theme.highlightColor, 1.08) : Kirigami.Theme.highlightColor) : Qt.alpha(Kirigami.Theme.textColor, chip.hovered ? .13 : .07)
        border { width: chip.visualFocus ? 2 : 0; color: chip.on ? Kirigami.Theme.textColor : Kirigami.Theme.highlightColor }
        Behavior on color { ColorAnimation { duration: Kirigami.Units.shortDuration } }
    }
    contentItem: Row {
        spacing: Kirigami.Units.smallSpacing * 1.5
        Symbol { visible: chip.symbol; symbol: chip.symbol; color: chip.ink; opacity: chip.on ? 1 : .75; width: Math.round(Kirigami.Units.gridUnit * .85); height: width; anchors.verticalCenter: parent.verticalCenter }
        QQC2.Label { text: chip.text; color: chip.ink; anchors.verticalCenter: parent.verticalCenter }
        Symbol { visible: chip.removable || chip.opens; symbol: chip.removable ? "close" : "next"; rotation: chip.removable ? 0 : 90; color: chip.ink; opacity: .75; width: Math.round(Kirigami.Units.gridUnit * .7); height: width; anchors.verticalCenter: parent.verticalCenter }
    }
}
