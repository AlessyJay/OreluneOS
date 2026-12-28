import QtQuick
import org.kde.kirigami as Kirigami

Kirigami.Icon {
    property string symbol
    implicitWidth: Math.round(Kirigami.Units.gridUnit * .95)
    implicitHeight: implicitWidth
    source: symbol ? `orelune-${symbol}-symbolic` : ""
    isMask: true
    color: Kirigami.Theme.textColor
}
