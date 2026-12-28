import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

RowLayout {
    property alias text: label.text
    property string action
    signal acted
    Layout.fillWidth: true
    QQC2.Label { id: label; Layout.fillWidth: true; elide: Text.ElideRight; font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.35; font.weight: Font.Bold; Accessible.role: Accessible.Heading }
    Pill { visible: parent.action; look: "plain"; text: parent.action; onClicked: parent.acted() }
}
