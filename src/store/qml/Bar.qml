// A thin scroll bar that lies on the page, as those of phones do, but can be dragged
import QtQuick
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami

T.ScrollBar {
    id: bar
    implicitWidth: 12
    implicitHeight: 12
    padding: 3
    minimumSize: .06
    visible: size < 1
    contentItem: Rectangle {
        implicitWidth: 6
        implicitHeight: 6
        radius: 3
        color: Qt.alpha(Kirigami.Theme.textColor, bar.pressed ? .5 : bar.hovered ? .38 : .2)
        Behavior on color { ColorAnimation { duration: Kirigami.Units.shortDuration } }
    }
}
