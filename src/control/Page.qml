// A page of the Control Centre: a way back, a title and what is on it
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3

FocusScope {
    id: page

    property string title
    property alias extra: extra.data
    default property alias content: content.data
    property int rows: 24 // how high the panel becomes for this page, in lines of text

    ColumnLayout {
        anchors.fill: parent
        spacing: Kirigami.Units.largeSpacing

        RowLayout {
            Layout.preferredHeight: Kirigami.Units.gridUnit * 1.9
            spacing: Kirigami.Units.largeSpacing
            PC3.AbstractButton {
                id: back
                Layout.preferredWidth: Kirigami.Units.gridUnit * 1.6
                Layout.preferredHeight: Layout.preferredWidth
                focus: true
                Accessible.name: i18nd("orelune", "Back")
                onClicked: page.QQC2.StackView.view.pop()
                Keys.onReturnPressed: clicked()
                background: Rectangle { radius: width / 2; color: Qt.alpha(Kirigami.Theme.textColor, back.hovered ? .16 : .08); border { width: back.visualFocus ? 2 : 0; color: Kirigami.Theme.highlightColor } }
                contentItem: Item { Kirigami.Icon { anchors.centerIn: parent; width: 16; height: 16; source: "orelune-back-symbolic" } }
            }
            PC3.Label { Layout.fillWidth: true; text: page.title; elide: Text.ElideRight; font.weight: Font.Bold; font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.15 }
            Row { id: extra }
        }
        PC3.ScrollView {
            id: scroll
            Layout.fillWidth: true
            Layout.fillHeight: true
            PC3.ScrollBar.horizontal.policy: PC3.ScrollBar.AlwaysOff
            contentWidth: availableWidth
            ColumnLayout { id: content; width: scroll.availableWidth; spacing: Kirigami.Units.largeSpacing }
        }
    }
}
