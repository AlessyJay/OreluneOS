// Where the login and lock screens put their parts: the person and the password in the lower half, the other buttons at the bottom.
// KDE's screens fill it, so it has the properties of KDE's own file of this name
import QtQuick
import QtQuick.Layouts
import org.kde.breeze.components as Breeze
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3

FocusScope {
    id: root

    property alias notificationMessage: message.text
    property alias actionItems: actions.children
    property alias actionItemsVisible: actions.visible
    property alias userListModel: users.model
    property alias userListCurrentIndex: users.currentIndex
    property alias userListCurrentItem: users.currentItem
    property bool showUserList: true
    property alias userList: users
    property real fontSize: Kirigami.Theme.defaultFont.pointSize + 2
    default property alias _children: inner.children
    signal userSelected()

    function playHighlightAnimation() { bounce.start(); }

    Breeze.UserList {
        id: users
        visible: root.showUserList && y > 0
        anchors { bottom: prompts.top; bottomMargin: Kirigami.Units.gridUnit * (constrainText ? 2.5 : 1.2); left: parent.left; right: parent.right }
        scale: .78 // KDE's pictures are large
        transformOrigin: Item.Bottom
        fontSize: root.fontSize + 1
        onUserSelected: root.userSelected()
    }

    ColumnLayout {
        id: prompts
        y: Math.round(parent.height * .66)
        anchors { left: parent.left; right: parent.right }
        spacing: Kirigami.Units.largeSpacing

        ColumnLayout {
            id: inner
            Layout.alignment: Qt.AlignHCenter
            Layout.maximumWidth: Kirigami.Units.gridUnit * 14
        }
        PC3.Label {
            id: message
            Layout.alignment: Qt.AlignHCenter
            Layout.fillWidth: true
            Layout.maximumWidth: Kirigami.Units.gridUnit * 20
            horizontalAlignment: Text.AlignHCenter
            font.pointSize: root.fontSize
            textFormat: Text.PlainText
            wrapMode: Text.WordWrap
            SequentialAnimation {
                id: bounce
                NumberAnimation { target: message; property: "scale"; to: 1.1; duration: Kirigami.Units.longDuration; easing.type: Easing.OutQuad }
                NumberAnimation { target: message; property: "scale"; to: 1; duration: Kirigami.Units.longDuration; easing.type: Easing.InQuad }
            }
        }
    }

    Row {
        id: actions
        // KDE makes this screen 3 lines higher than the monitor
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: Kirigami.Units.gridUnit * 5 }
    }
}
