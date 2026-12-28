// The store's button. look: filled for the one main thing, tinted beside it, plain for the rest, danger for what can't be undone
import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

QQC2.AbstractButton {
    id: pill

    property string look: "tinted"
    property string symbol
    property bool trailing // the symbol comes after the text
    readonly property color paper: look === "filled" ? Kirigami.Theme.highlightColor : look === "danger" ? Kirigami.Theme.negativeTextColor
                                 : look === "tinted" ? Kirigami.Theme.highlightColor : Kirigami.Theme.textColor
    readonly property color ink: look === "filled" ? Kirigami.Theme.highlightedTextColor : look === "danger" ? Kirigami.Theme.negativeTextColor
                               : look === "tinted" ? Kirigami.Theme.linkColor : Kirigami.Theme.textColor

    implicitHeight: Math.round(Kirigami.Units.gridUnit * 1.7)
    leftPadding: text ? Math.round(height * .48) : 0
    rightPadding: leftPadding
    implicitWidth: Math.max(implicitHeight, contentItem.implicitWidth + leftPadding + rightPadding)
    focusPolicy: Qt.StrongFocus
    opacity: enabled ? 1 : .45
    scale: down ? .97 : 1
    Behavior on scale { NumberAnimation { duration: Kirigami.Units.shortDuration; easing.type: Easing.OutCubic } }
    Accessible.name: text
    Keys.onReturnPressed: clicked()

    background: Rectangle {
        radius: height / 2
        color: pill.look === "filled" ? (pill.hovered ? Qt.lighter(pill.paper, 1.08) : pill.paper) : Qt.alpha(pill.paper, (pill.look === "plain" ? .07 : .15) + (pill.hovered ? .06 : 0))
        border { width: pill.visualFocus ? 2 : 0; color: pill.look === "filled" ? Kirigami.Theme.textColor : Kirigami.Theme.highlightColor }
        Behavior on color { ColorAnimation { duration: Kirigami.Units.shortDuration } }
    }
    contentItem: Item {
        implicitWidth: line.implicitWidth
        Row {
            id: line
            anchors.centerIn: parent
            spacing: Kirigami.Units.smallSpacing * 1.5
            layoutDirection: pill.trailing ? Qt.RightToLeft : Qt.LeftToRight
            Symbol { visible: pill.symbol; symbol: pill.symbol; color: pill.ink; anchors.verticalCenter: parent.verticalCenter }
            QQC2.Label { visible: text; text: pill.text; color: pill.ink; font.weight: Font.DemiBold; anchors.verticalCenter: parent.verticalCenter }
        }
    }
}
