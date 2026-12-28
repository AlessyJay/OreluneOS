// Get, then how far it is, then Open
import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import Orelune.Backend

Item {
    id: root

    required property App app
    property bool large
    readonly property bool busy: app.job !== ""

    implicitWidth: Math.max(Kirigami.Units.gridUnit * (large ? 7.5 : 3.7), busy ? work.implicitWidth : button.implicitWidth)
    implicitHeight: Math.round(Kirigami.Units.gridUnit * (large ? 2.1 : 1.6))

    Pill {
        id: button
        anchors.fill: parent
        visible: !root.busy && (!root.app.installed || root.app.openable)
        look: root.large ? "filled" : root.app.installed ? "plain" : "tinted"
        text: root.app.installed ? i18nd("orelune", "Open") : i18nd("orelune", "Get")
        Accessible.name: `${text}: ${root.app.name}`
        onClicked: root.app.installed ? Store.open(root.app) : Store.install(root.app)
    }
    QQC2.Label {
        anchors.centerIn: parent
        visible: !root.busy && root.app.installed && !root.app.openable
        text: i18nd("orelune", "Installed")
        opacity: .7
    }
    QQC2.AbstractButton {
        id: work
        anchors.fill: parent
        visible: root.busy
        implicitWidth: label.implicitWidth + Kirigami.Units.gridUnit * 2.4
        focusPolicy: Qt.StrongFocus
        Accessible.name: i18nd("orelune", "Cancel: %1", root.app.name)
        QQC2.ToolTip.text: i18nd("orelune", "Cancel")
        QQC2.ToolTip.visible: hovered
        onClicked: Store.cancel(root.app)
        Keys.onReturnPressed: clicked()
        background: Rectangle {
            radius: height / 2
            color: Qt.alpha(Kirigami.Theme.highlightColor, .15)
            border { width: work.visualFocus ? 2 : 0; color: Kirigami.Theme.highlightColor }
            Item { // fills up from the left, inside the round ends
                clip: true
                height: parent.height
                width: Math.max(0, parent.width * root.app.progress)
                Behavior on width { NumberAnimation { duration: Kirigami.Units.longDuration } }
                Rectangle { width: work.width; height: work.height; radius: height / 2; color: Qt.alpha(Kirigami.Theme.highlightColor, .35) }
            }
        }
        contentItem: Item {
            QQC2.Label {
                id: label
                anchors { verticalCenter: parent.verticalCenter; horizontalCenter: parent.horizontalCenter; horizontalCenterOffset: -Kirigami.Units.gridUnit * .35 }
                font.features: { "tnum": 1 }
                font.weight: Font.DemiBold
                text: root.app.job === "waiting" ? i18nd("orelune", "Waiting") : root.app.job === "removing" ? i18nd("orelune", "Removing")
                    : root.app.progress > 0 ? Math.min(99, Math.round(root.app.progress * 100)).toLocaleString(Qt.locale(), "f", 0) + " %" : i18nd("orelune", "Starting")
            }
            Symbol { anchors { right: parent.right; rightMargin: Kirigami.Units.gridUnit * .5; verticalCenter: parent.verticalCenter } symbol: "close"; opacity: work.hovered ? 1 : .6; width: Math.round(Kirigami.Units.gridUnit * .7); height: width }
        }
    }
}
