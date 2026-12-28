// A thick slider with its symbol inside, for sound and brightness
import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami

T.Slider {
    id: level

    property string symbol
    signal symbolClicked

    Layout.fillWidth: true
    implicitHeight: Math.round(Kirigami.Units.gridUnit * 1.55)
    stepSize: .05
    from: 0
    to: 1

    background: Rectangle {
        radius: height / 2
        color: Qt.alpha(Kirigami.Theme.textColor, .1)
        border { width: level.visualFocus ? 2 : 0; color: Kirigami.Theme.textColor }

        Rectangle {
            width: Math.max(parent.height, level.position * parent.width)
            height: parent.height
            radius: height / 2
            color: Kirigami.Theme.highlightColor
            opacity: level.enabled ? 1 : .4
            Rectangle { // the grip
                anchors { right: parent.right; rightMargin: 3; verticalCenter: parent.verticalCenter }
                width: parent.height - 6; height: width; radius: width / 2
                color: "white"
                visible: level.position * parent.parent.width > parent.height * 1.9
            }
        }
        Kirigami.Icon {
            x: (parent.height - width) / 2
            anchors.verticalCenter: parent.verticalCenter
            width: Kirigami.Units.gridUnit * .95
            height: width
            source: `orelune-${level.symbol}-symbolic`
            isMask: true
            color: Kirigami.Theme.highlightedTextColor
        }
    }
    handle: null

    MouseArea {
        width: parent.height
        height: parent.height
        onClicked: level.symbolClicked()
    }
}
