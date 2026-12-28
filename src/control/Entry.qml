// One line of a list on a page
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3

PC3.AbstractButton {
    id: entry

    property string symbol
    property string status
    property bool on
    property bool busy
    property bool locked

    Layout.fillWidth: true
    implicitHeight: Kirigami.Units.gridUnit * 2.5
    leftPadding: Kirigami.Units.smallSpacing * 1.5
    rightPadding: Kirigami.Units.largeSpacing
    Accessible.name: text
    Accessible.description: status
    Keys.onReturnPressed: clicked()
    background: Rectangle {
        radius: 12
        color: Qt.alpha(Kirigami.Theme.textColor, entry.hovered ? .09 : 0)
        border { width: entry.visualFocus ? 2 : 0; color: Kirigami.Theme.highlightColor }
    }
    contentItem: RowLayout {
        spacing: Kirigami.Units.largeSpacing
        Rectangle {
            implicitWidth: Kirigami.Units.gridUnit * 1.7
            implicitHeight: implicitWidth
            radius: width / 2
            color: entry.on ? Kirigami.Theme.highlightColor : Qt.alpha(Kirigami.Theme.textColor, .1)
            Kirigami.Icon {
                anchors.centerIn: parent
                width: Kirigami.Units.gridUnit * .95
                height: width
                source: `orelune-${entry.symbol}-symbolic`
                isMask: true
                color: entry.on ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor
            }
        }
        ColumnLayout {
            spacing: 0
            PC3.Label { Layout.fillWidth: true; text: entry.text; textFormat: Text.PlainText; elide: Text.ElideRight }
            PC3.Label { Layout.fillWidth: true; visible: text; text: entry.status; textFormat: Text.PlainText; elide: Text.ElideRight; font: Kirigami.Theme.smallFont; opacity: .7 }
        }
        PC3.BusyIndicator { visible: entry.busy; running: visible; implicitWidth: 20; implicitHeight: 20 }
        Kirigami.Icon { visible: entry.locked; source: "orelune-lock-symbolic"; implicitWidth: 14; implicitHeight: 14; opacity: .5 }
    }
}
