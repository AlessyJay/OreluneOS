// The clock of the login and lock screens: the day above, the time large below it
import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.clock as PlasmaClock
import org.kde.plasma.components as PC3

Column {
    id: clock

    // Without a graphics card there is no shadow behind the text: an outline takes its place
    component Line: PC3.Label {
        anchors.horizontalCenter: parent.horizontalCenter
        textFormat: Text.PlainText
        style: GraphicsInfo.api === GraphicsInfo.Software ? Text.Outline : Text.Normal
        styleColor: Kirigami.Theme.backgroundColor
        renderType: Text.NativeRendering
    }

    PlasmaClock.Clock { id: now; trackSeconds: Qt.locale().timeFormat(Locale.ShortFormat).includes("s") }
    Line {
        text: Qt.formatDate(now.dateTime, Qt.locale(), Locale.LongFormat)
        font { pointSize: Math.round(Kirigami.Theme.defaultFont.pointSize * 1.9); weight: Font.DemiBold }
    }
    Line {
        text: Qt.formatTime(now.dateTime, Qt.locale(), Locale.ShortFormat)
        font { pointSize: Math.round(Kirigami.Theme.defaultFont.pointSize * 8.4); weight: Font.Bold; letterSpacing: -3; features: { "tnum": 1 } }
    }
}
