import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3

PC3.Button {
    id: button
    Kirigami.Theme.inherit: true
    background: Rectangle {
        radius: height / 2
        color: Qt.alpha(Kirigami.Theme.textColor, button.down ? .4 : button.hovered || button.activeFocus ? .3 : .18)
        border { width: button.activeFocus ? 2 : 0; color: Kirigami.Theme.textColor }
    }
}
