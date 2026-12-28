// One app in a list. Everything about it opens its page, but for the button
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import Orelune.Backend

QQC2.AbstractButton {
    id: row

    required property App app
    property string note: app.summary
    property bool facts: true // stars and size below
    default property alias more: extra.data // buttons after "Open"
    signal opened(App app)

    implicitHeight: Math.round(Kirigami.Units.gridUnit * (facts ? 4.5 : 3.6))
    padding: Kirigami.Units.largeSpacing
    focusPolicy: Qt.StrongFocus
    Accessible.name: app.name
    Accessible.description: note
    onClicked: opened(app)
    Keys.onReturnPressed: clicked()

    background: Rectangle {
        radius: 14
        color: Qt.alpha(Kirigami.Theme.textColor, row.hovered ? .06 : 0)
        border { width: row.visualFocus ? 2 : 0; color: Kirigami.Theme.highlightColor }
        Behavior on color { ColorAnimation { duration: Kirigami.Units.shortDuration } }
    }
    contentItem: RowLayout {
        spacing: Kirigami.Units.largeSpacing * 1.5

        AppIcon { icon: row.app.icon; implicitWidth: Math.round(Kirigami.Units.gridUnit * (row.facts ? 3 : 2.4)) }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1
            RowLayout {
                spacing: Kirigami.Units.smallSpacing
                QQC2.Label { Layout.fillWidth: true; Layout.maximumWidth: Math.ceil(implicitWidth); text: row.app.name; textFormat: Text.PlainText; elide: Text.ElideRight; font.weight: Font.DemiBold }
                Symbol { visible: row.app.verified; symbol: "verified"; color: Kirigami.Theme.linkColor; implicitWidth: Math.round(Kirigami.Units.gridUnit * .75) }
                Item { Layout.fillWidth: true }
            }
            QQC2.Label { Layout.fillWidth: true; text: row.note; textFormat: Text.PlainText; elide: Text.ElideRight; opacity: .75 }
            RowLayout {
                visible: row.facts
                spacing: Kirigami.Units.smallSpacing
                opacity: .65
                Symbol { visible: row.app.votes >= 5; symbol: "star-full"; implicitWidth: Math.round(Kirigami.Units.gridUnit * .65) }
                QQC2.Label { visible: row.app.votes >= 5; text: row.app.stars.toLocaleString(Qt.locale(), "f", 1); font: Kirigami.Theme.smallFont; Layout.rightMargin: Kirigami.Units.largeSpacing }
                QQC2.Label { text: Words.size(row.app.offers[row.app.chosen]?.download || row.app.offers[row.app.chosen]?.size || 0); font: Kirigami.Theme.smallFont }
            }
        }
        GetButton { app: row.app }
        RowLayout { id: extra; visible: children.length > 0 }
    }
}
