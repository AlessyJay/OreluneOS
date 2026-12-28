import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import Orelune.Backend

Scroll {
    id: home

    signal opened(App app)
    signal go(string where)
    signal look(string text)

    // Flathub's app of the day, on a sheet in the colour that its makers chose
    QQC2.AbstractButton {
        id: today
        readonly property App app: Store.today
        readonly property var picture: app?.details().pictures?.[0] ?? null
        readonly property color paper: app?.colour || Kirigami.Theme.highlightColor
        readonly property color ink: paper.r * .3 + paper.g * .59 + paper.b * .11 > .58 ? "#14151a" : "#ffffff"

        visible: app !== null
        Layout.fillWidth: true
        implicitHeight: Kirigami.Units.gridUnit * 13
        focusPolicy: Qt.StrongFocus
        Accessible.name: i18nd("orelune", "App of the day: %1", app?.name ?? "")
        onClicked: home.opened(app)
        Keys.onReturnPressed: clicked()
        background: Rectangle {
            radius: 22
            color: today.paper
            border { width: today.visualFocus ? 3 : 0; color: Kirigami.Theme.textColor }
        }
        contentItem: Item {
            ColumnLayout {
                anchors { left: parent.left; top: parent.top; bottom: parent.bottom; margins: Kirigami.Units.gridUnit * 1.6 }
                width: (parent.width - Kirigami.Units.gridUnit * 3) * (today.picture ? .44 : 1)
                spacing: Kirigami.Units.smallSpacing
                QQC2.Label { text: i18nd("orelune", "App of the day"); color: today.ink; opacity: .8 }
                Item { Layout.fillHeight: true }
                AppIcon { icon: today.app?.icon ?? ""; implicitWidth: Kirigami.Units.gridUnit * 3.6; Layout.bottomMargin: Kirigami.Units.smallSpacing }
                QQC2.Label { Layout.fillWidth: true; text: today.app?.name ?? ""; textFormat: Text.PlainText; elide: Text.ElideRight; color: today.ink; font.pointSize: Kirigami.Theme.defaultFont.pointSize * 2; font.weight: Font.Bold }
                QQC2.Label { Layout.fillWidth: true; text: today.app?.summary ?? ""; textFormat: Text.PlainText; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight; color: today.ink; opacity: .85 }
            }
            Item { // its picture leaves the sheet at the bottom
                visible: today.picture !== null
                anchors { right: parent.right; rightMargin: Kirigami.Units.gridUnit * 1.6; top: parent.top; topMargin: Kirigami.Units.gridUnit * 1.6; bottom: parent.bottom }
                width: parent.width * .5
                clip: true
                Image {
                    width: parent.width
                    source: today.picture?.large ?? ""
                    sourceSize.width: Math.ceil(width * Screen.devicePixelRatio)
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    opacity: status === Image.Ready ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: Kirigami.Units.longDuration * 2 } }
                }
            }
        }
    }

    // For people who come from another system: the name they know, and what does its job here
    ColumnLayout {
        Layout.fillWidth: true
        spacing: Kirigami.Units.largeSpacing
        Heading { text: i18nd("orelune", "New here? Find your old programs") }
        Flow {
            Layout.fillWidth: true
            spacing: Kirigami.Units.largeSpacing
            Repeater {
                model: {
                    const all = Store.replacements();
                    return ["Microsoft Office", "Adobe Photoshop", "Microsoft Outlook", "iTunes", "Adobe Premiere", "Adobe Acrobat", "WinRAR", "AutoCAD"].map(name => all.find(one => one.name === name)).filter(one => one);
                }
                delegate: QQC2.AbstractButton {
                    id: old
                    required property var modelData
                    implicitHeight: Math.round(Kirigami.Units.gridUnit * 2.5)
                    leftPadding: Kirigami.Units.gridUnit * .9
                    rightPadding: Kirigami.Units.gridUnit * .5
                    focusPolicy: Qt.StrongFocus
                    Accessible.name: i18nd("orelune", "Instead of %1", modelData.name)
                    onClicked: home.look(modelData.name)
                    Keys.onReturnPressed: clicked()
                    background: Rectangle { radius: height / 2; color: Qt.alpha(Kirigami.Theme.textColor, old.hovered ? .11 : .06); border { width: old.visualFocus ? 2 : 0; color: Kirigami.Theme.highlightColor } }
                    contentItem: Row {
                        spacing: Kirigami.Units.largeSpacing
                        QQC2.Label { text: old.modelData.name; anchors.verticalCenter: parent.verticalCenter }
                        Symbol { symbol: "next"; opacity: .5; width: Math.round(Kirigami.Units.gridUnit * .7); height: width; anchors.verticalCenter: parent.verticalCenter }
                        Row {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 2
                            Repeater { model: old.modelData.apps.slice(0, 3); AppIcon { required property App modelData; icon: modelData.icon; implicitWidth: Math.round(Kirigami.Units.gridUnit * 1.6) } }
                        }
                    }
                }
            }
        }
    }

    Shelf { Layout.fillWidth: true; title: i18nd("orelune", "Popular"); sort: "popular"; onOpened: app => home.opened(app) }
    Shelf { Layout.fillWidth: true; title: i18nd("orelune", "New in the store"); sort: "new"; rows: 2; onOpened: app => home.opened(app) }
    Shelf { Layout.fillWidth: true; title: i18nd("orelune", "Never goes online, never sees your files"); filter: ({ offline: true, private: true }); rows: 2; onOpened: app => home.opened(app) }
    Shelf { Layout.fillWidth: true; title: i18nd("orelune", "Games"); filter: ({ category: "games" }); sort: "popular"; rows: 2; action: i18nd("orelune", "See all"); onActed: home.go("games"); onOpened: app => home.opened(app) }
}
