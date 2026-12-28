// A heading and the first apps of a search, in columns
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import Orelune.Backend

ColumnLayout {
    id: shelf

    property alias title: heading.text
    property alias action: heading.action
    property alias sort: results.sort
    property alias filter: results.filter
    property int rows: 3
    readonly property int columns: Math.max(2, Math.floor(width / (Kirigami.Units.gridUnit * 17)))
    signal opened(App app)
    signal acted

    visible: results.count > 0
    spacing: Kirigami.Units.smallSpacing
    Heading { id: heading; onActed: shelf.acted() }
    GridLayout {
        Layout.fillWidth: true
        Layout.leftMargin: -Kirigami.Units.largeSpacing
        Layout.rightMargin: -Kirigami.Units.largeSpacing
        columns: shelf.columns
        uniformCellWidths: true
        columnSpacing: Kirigami.Units.largeSpacing
        rowSpacing: 0
        Repeater {
            model: Results { id: results; limit: shelf.columns * shelf.rows }
            AppRow { Layout.fillWidth: true; Layout.preferredWidth: 1; onOpened: app => shelf.opened(app) }
        }
    }
}
