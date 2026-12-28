import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import Orelune.Backend

Scroll {
    id: page
    signal opened(App app)
    gap: Kirigami.Units.largeSpacing

    RowLayout {
        Layout.fillWidth: true
        spacing: Kirigami.Units.largeSpacing
        Heading { text: i18nd("orelune", "Installed") }
        QQC2.TextField { id: word; Layout.preferredWidth: Kirigami.Units.gridUnit * 13; placeholderText: i18nd("orelune", "Find an installed app") }
    }
    ColumnLayout {
        Layout.fillWidth: true
        Layout.leftMargin: -Kirigami.Units.largeSpacing
        Layout.rightMargin: -Kirigami.Units.largeSpacing
        spacing: 0
        Repeater {
            model: Results { text: word.text; filter: ({ here: true }); sort: "name" }
            AppRow {
                id: row
                Layout.fillWidth: true
                facts: false
                note: `${Words.size(app.offers[app.chosen]?.size ?? 0)}   ${app.summary}`
                onOpened: app => page.opened(app)
                Pill { visible: !row.app.job; look: "plain"; text: i18nd("orelune", "Remove"); Accessible.name: `${text}: ${row.app.name}`; implicitHeight: Math.round(Kirigami.Units.gridUnit * 1.6); onClicked: Store.askRemoval(row.app) }
            }
        }
    }
}
