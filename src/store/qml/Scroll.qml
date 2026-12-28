// A page that scrolls, its content in a column that doesn't get too wide
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

Flickable {
    id: view

    default property alias items: column.data
    property alias gap: column.spacing
    readonly property int margin: Kirigami.Units.gridUnit * 1.5

    contentHeight: column.implicitHeight + margin * 2
    boundsBehavior: Flickable.StopAtBounds
    clip: true
    QQC2.ScrollBar.vertical: Bar {}
    Kirigami.WheelHandler { target: view }

    ColumnLayout {
        id: column
        x: Math.max(view.margin, (view.width - width) / 2)
        y: view.margin
        width: Math.min(view.width - view.margin * 2, Kirigami.Units.gridUnit * 72)
        spacing: Kirigami.Units.gridUnit * 1.6
    }
}
