import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.extras as PlasmaExtras

PlasmaExtras.PasswordField {
    id: field
    Kirigami.Theme.inherit: true // light on the wallpaper, whatever the desktop is
    color: Kirigami.Theme.textColor
    placeholderTextColor: Qt.alpha(Kirigami.Theme.textColor, .7)
    leftPadding: Kirigami.Units.gridUnit * .9
    background: Rectangle {
        implicitHeight: Kirigami.Units.gridUnit * 2
        radius: height / 2
        color: Qt.alpha(Kirigami.Theme.textColor, .18)
        border { width: 1; color: Qt.alpha(Kirigami.Theme.textColor, field.activeFocus ? .5 : .2) }
    }
}
