// A round button with a word below, with KDE's own handling of keys and shortcuts
import QtQuick
import org.kde.breeze.components as Breeze
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3

Breeze.ActionButton {
    id: button

    readonly property string symbol: ({ "system-suspend": "sleep", "system-suspend-hibernate": "sleep", "system-hibernate": "sleep", "system-reboot": "restart", "system-shutdown": "power",
        "system-switch-user": "users", "system-user-list": "users", "system-user-prompt": "user" })[icon.name] ?? ""

    visible: enabled || !parent?.enabled // what this computer cannot do is left out
    icon { width: 18; height: 18 }
    padding: 11
    spacing: padding + Kirigami.Units.smallSpacing
    font: Kirigami.Theme.smallFont

    background: Rectangle {
        implicitWidth: 40
        implicitHeight: 40
        width: 40
        height: 40
        radius: 20
        color: Qt.alpha(Kirigami.Theme.textColor, button.down ? .36 : button.hovered || button.activeFocus ? .28 : .16)
        border { width: button.activeFocus ? 2 : 0; color: Kirigami.Theme.textColor }
        Behavior on color { ColorAnimation { duration: Kirigami.Units.shortDuration } }
    }
    contentItem: Column {
        spacing: button.spacing
        Kirigami.Icon {
            anchors.horizontalCenter: parent.horizontalCenter
            implicitWidth: 18
            implicitHeight: 18
            source: button.symbol ? `orelune-${button.symbol}-symbolic` : button.icon.name
        }
        PC3.Label {
            anchors.horizontalCenter: parent.horizontalCenter
            text: button.Kirigami.MnemonicData.richTextLabel
            textFormat: Text.StyledText
            style: button.softwareRendering ? Text.Outline : Text.Normal
            styleColor: Kirigami.Theme.backgroundColor
        }
    }
}
