// A question in the middle of the window
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

QQC2.Popup {
    id: sheet

    property string title
    property string text
    property string accept
    property string look: "filled"
    default property alias more: extra.data
    signal accepted

    parent: QQC2.Overlay.overlay
    anchors.centerIn: parent
    width: Math.min(Kirigami.Units.gridUnit * 26, parent.width - Kirigami.Units.gridUnit * 4)
    padding: Kirigami.Units.gridUnit * 1.3
    modal: true
    focus: true
    QQC2.Overlay.modal: Rectangle { color: Qt.rgba(0, 0, 0, .45) }
    enter: Transition { ParallelAnimation {
        NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Kirigami.Units.longDuration }
        NumberAnimation { property: "scale"; from: .96; to: 1; duration: Kirigami.Units.longDuration; easing.type: Easing.OutCubic }
    } }
    exit: Transition { NumberAnimation { property: "opacity"; to: 0; duration: Kirigami.Units.shortDuration } }
    background: Rectangle { radius: 20; color: Kirigami.Theme.backgroundColor; border { width: 1; color: Qt.alpha(Kirigami.Theme.textColor, .12) } }

    contentItem: ColumnLayout {
        spacing: Kirigami.Units.largeSpacing
        QQC2.Label { Layout.fillWidth: true; text: sheet.title; textFormat: Text.PlainText; wrapMode: Text.Wrap; font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.25; font.weight: Font.Bold }
        QQC2.Label { Layout.fillWidth: true; visible: text; text: sheet.text; textFormat: Text.PlainText; wrapMode: Text.Wrap; lineHeight: 1.15; opacity: .85 }
        ColumnLayout { id: extra; Layout.fillWidth: true; visible: children.length > 0; spacing: Kirigami.Units.smallSpacing }
        RowLayout {
            Layout.topMargin: Kirigami.Units.largeSpacing
            Layout.alignment: Qt.AlignRight
            spacing: Kirigami.Units.largeSpacing
            Pill { look: "plain"; text: i18nd("orelune", "Cancel"); onClicked: sheet.close(); focus: sheet.look === "danger" }
            Pill { look: sheet.look; text: sheet.accept; focus: sheet.look !== "danger"; onClicked: { sheet.close(); sheet.accepted(); } }
        }
    }
}
