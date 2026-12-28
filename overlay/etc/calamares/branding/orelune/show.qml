import QtQuick 2.15

Rectangle {
    color: "#1E1F24"
    function onActivate() {}
    function onLeave() {}
    Column {
        anchors.centerIn: parent
        spacing: 24
        Image { source: "logo.svg"; width: 140; height: 140; sourceSize.width: 280; anchors.horizontalCenter: parent.horizontalCenter }
        Text { text: "@NAME@"; color: "#F0F1F5"; font.pointSize: 22; anchors.horizontalCenter: parent.horizontalCenter }
    }
}
