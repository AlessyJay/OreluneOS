// An app's own picture: a file, an address, or the name of an icon of the system
import QtQuick
import org.kde.kirigami as Kirigami

Item {
    property string icon
    implicitHeight: implicitWidth
    readonly property bool picture: icon.includes("/")

    Image {
        id: image
        anchors.fill: parent
        source: parent.picture ? parent.icon : ""
        sourceSize: Qt.size(Math.ceil(width * Screen.devicePixelRatio), Math.ceil(height * Screen.devicePixelRatio))
        fillMode: Image.PreserveAspectFit
        asynchronous: true
        smooth: true
        mipmap: true
    }
    Kirigami.Icon {
        anchors.fill: parent
        visible: !parent.picture || image.status === Image.Error
        source: parent.picture ? "application-x-executable" : parent.icon
        fallback: "application-x-executable"
    }
}
