// A card with a round switch. Where there is more to choose, its text opens a page.
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3

Rectangle {
    id: tile

    property string symbol
    property string text
    property string status
    property bool on
    property bool opens
    signal toggle
    signal open

    Layout.fillWidth: true
    Layout.preferredWidth: 1
    implicitHeight: Kirigami.Units.gridUnit * 3
    radius: 16
    color: Qt.alpha(Kirigami.Theme.textColor, body.hovered || knob.hovered ? .1 : .06)
    Behavior on color { ColorAnimation { duration: Kirigami.Units.shortDuration } }

    RowLayout {
        anchors { fill: parent; leftMargin: Kirigami.Units.largeSpacing; rightMargin: Kirigami.Units.largeSpacing }
        spacing: Kirigami.Units.largeSpacing

        PC3.AbstractButton {
            id: knob
            Layout.preferredWidth: Kirigami.Units.gridUnit * 1.9
            Layout.preferredHeight: Layout.preferredWidth
            Accessible.role: Accessible.CheckBox
            Accessible.name: tile.text
            checked: tile.on
            onClicked: tile.toggle()
            Keys.onReturnPressed: clicked()
            scale: down ? .92 : 1
            Behavior on scale { NumberAnimation { duration: Kirigami.Units.shortDuration; easing.type: Easing.OutCubic } }
            background: Rectangle {
                radius: width / 2
                color: tile.on ? Kirigami.Theme.highlightColor : Qt.alpha(Kirigami.Theme.textColor, .13)
                border { width: knob.visualFocus ? 2 : 0; color: Kirigami.Theme.textColor }
                Behavior on color { ColorAnimation { duration: Kirigami.Units.longDuration } }
            }
            contentItem: Item {
                Kirigami.Icon {
                    anchors.centerIn: parent
                    width: Kirigami.Units.gridUnit * 1.05
                    height: width
                    source: `orelune-${tile.symbol}-symbolic`
                    isMask: true
                    color: tile.on ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor
                }
            }
        }
        PC3.AbstractButton {
            id: body
            Layout.fillWidth: true
            Layout.fillHeight: true
            Accessible.name: tile.text
            Accessible.description: tile.status
            // Without a page it would only repeat the switch for the keyboard
            focusPolicy: tile.opens ? Qt.StrongFocus : Qt.NoFocus
            onClicked: tile.opens ? tile.open() : tile.toggle()
            Keys.onReturnPressed: clicked()
            contentItem: RowLayout {
                spacing: 2
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    PC3.Label { Layout.fillWidth: true; text: tile.text; elide: Text.ElideRight; font.weight: Font.DemiBold; font.underline: body.visualFocus }
                    PC3.Label { Layout.fillWidth: true; text: tile.status; textFormat: Text.PlainText; elide: Text.ElideRight; font: Kirigami.Theme.smallFont; opacity: .7; visible: text }
                }
                Kirigami.Icon { visible: tile.opens; source: "orelune-next-symbolic"; implicitWidth: 14; implicitHeight: 14; opacity: .5 }
            }
        }
    }
}
