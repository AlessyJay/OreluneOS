import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import Orelune.Backend

Scroll {
    id: page

    function moment(time) { return `${Words.day(time)}  ${time.toLocaleTimeString(Qt.locale(), Locale.ShortFormat)}`; }
    readonly property int safety: Store.parts.filter(one => one.security).length
    property bool all // the list of system parts is open
    signal opened(App app)

    RowLayout {
        Layout.fillWidth: true
        spacing: Kirigami.Units.gridUnit
        Symbol {
            symbol: Store.updateCount ? "download" : Store.checking ? "restart" : "check"
            color: Store.updateCount ? Kirigami.Theme.linkColor : Kirigami.Theme.positiveTextColor
            implicitWidth: Kirigami.Units.gridUnit * 2.4
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            QQC2.Label {
                Layout.fillWidth: true
                font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.6
                font.weight: Font.Bold
                elide: Text.ElideRight
                text: Store.updating ? i18nd("orelune", "Installing updates") : Store.updateCount ? i18nd("orelune", "Updates are ready")
                    : Store.checking ? i18nd("orelune", "Looking for updates") : i18nd("orelune", "Everything is up to date")
            }
            QQC2.Label {
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                opacity: .75
                text: Store.updating ? i18nd("orelune", "You can keep working. Don't switch the computer off.")
                    : page.safety ? i18nd("orelune", "Some of them close security holes, so don't wait long.")
                    : Store.updateCount ? i18nd("orelune", "Install them when it suits you.") : i18nd("orelune", "Security updates install themselves in the background.")
            }
        }
        Pill { visible: !Store.updating && !Store.checking; look: "plain"; symbol: "restart"; text: i18nd("orelune", "Look again"); onClicked: Store.checkUpdates(true) }
        QQC2.BusyIndicator { visible: Store.checking; implicitWidth: Kirigami.Units.gridUnit * 1.7; implicitHeight: implicitWidth }
        Pill { visible: !Store.updating && Store.updateCount > 0; look: "filled"; text: i18nd("orelune", "Update all"); enabled: !Store.checking; onClicked: Store.updateAll() }
    }
    QQC2.ProgressBar { Layout.fillWidth: true; visible: Store.updating; value: Store.updateProgress; indeterminate: Store.updateProgress === 0; Accessible.name: i18nd("orelune", "Installing updates") }
    QQC2.Label { Layout.fillWidth: true; visible: text; text: Store.updateError === "cancelled" ? "" : Store.updateError; textFormat: Text.PlainText; wrapMode: Text.Wrap; color: Kirigami.Theme.negativeTextColor }

    Rectangle {
        visible: Store.restartNeeded && !Store.updating
        Layout.fillWidth: true
        implicitHeight: Kirigami.Units.gridUnit * 3
        radius: 16
        color: Qt.alpha(Kirigami.Theme.neutralTextColor, .14)
        RowLayout {
            anchors { fill: parent; leftMargin: Kirigami.Units.gridUnit; rightMargin: Kirigami.Units.largeSpacing }
            QQC2.Label { Layout.fillWidth: true; elide: Text.ElideRight; font.weight: Font.DemiBold; text: i18nd("orelune", "Restart to finish an update") }
            Pill { text: i18nd("orelune", "Restart"); onClicked: Store.restart() }
        }
    }

    ColumnLayout {
        visible: Store.updates.length > 0
        Layout.fillWidth: true
        spacing: 0
        Heading { text: i18nd("orelune", "Apps") }
        Repeater {
            model: Store.updates
            AppRow { required property var modelData; Layout.fillWidth: true; Layout.leftMargin: -Kirigami.Units.largeSpacing; app: modelData.app; facts: false; note: modelData.version ? i18nd("orelune", "Version %1", modelData.version) : app.summary; onOpened: app => page.opened(app) }
        }
    }
    ColumnLayout {
        visible: Store.parts.length > 0
        Layout.fillWidth: true
        spacing: Kirigami.Units.smallSpacing
        Heading { text: i18nd("orelune", "System"); action: page.all ? i18nd("orelune", "Hide the list") : i18nd("orelune", "Show the list"); onActed: page.all = !page.all }
        QQC2.Label { Layout.fillWidth: true; opacity: .75; text: page.safety ? i18nd("orelune", "Parts of the system: %1. For security: %2.", Store.parts.length, page.safety) : i18nd("orelune", "Parts of the system: %1.", Store.parts.length) }
        Repeater {
            model: page.all ? Store.parts : []
            RowLayout {
                required property var modelData
                Layout.fillWidth: true
                spacing: Kirigami.Units.largeSpacing
                Symbol { symbol: "shield"; opacity: modelData.security ? 1 : 0; color: Kirigami.Theme.neutralTextColor; implicitWidth: Math.round(Kirigami.Units.gridUnit * .85); Accessible.name: modelData.security ? i18nd("orelune", "Security") : "" }
                QQC2.Label { text: modelData.name; Layout.preferredWidth: Kirigami.Units.gridUnit * 17; elide: Text.ElideRight }
                QQC2.Label { Layout.fillWidth: true; text: modelData.version; elide: Text.ElideRight; opacity: .65 }
            }
        }
    }

    ColumnLayout {
        visible: Store.canGoBack
        Layout.fillWidth: true
        spacing: Kirigami.Units.smallSpacing
        Heading { text: i18nd("orelune", "Go back to an earlier state"); action: Store.restoring || Store.updating ? "" : i18nd("orelune", "Remember today's state"); onActed: Store.makeRestorePoint() }
        QQC2.Label { Layout.fillWidth: true; wrapMode: Text.Wrap; opacity: .75; text: Store.restorePoints.length ? i18nd("orelune", "If something stopped working, take the system and its apps back. Your own files stay as they are.") : i18nd("orelune", "The system remembers its state before every update. The first one will show here.") }
        QQC2.ProgressBar { Layout.fillWidth: true; visible: Store.restoring; indeterminate: true }
        Repeater {
            model: Store.restorePoints
            RowLayout {
                required property var modelData
                Layout.fillWidth: true
                Layout.topMargin: Kirigami.Units.smallSpacing
                spacing: Kirigami.Units.largeSpacing * 1.5
                Symbol { symbol: "undo"; opacity: .7 }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    QQC2.Label { Layout.fillWidth: true; elide: Text.ElideRight; font.weight: Font.DemiBold; text: page.moment(modelData.time) }
                    QQC2.Label { opacity: .7; text: modelData.kind === "update" ? i18nd("orelune", "Before an update") : modelData.kind === "back" ? i18nd("orelune", "Before going back") : i18nd("orelune", "Remembered by you") }
                }
                Pill { look: "plain"; enabled: !Store.restoring && !Store.updating; text: i18nd("orelune", "Forget"); onClicked: Store.removeRestorePoint(modelData.id) }
                Pill { enabled: !Store.restoring && !Store.updating; text: i18nd("orelune", "Go back"); onClicked: { sure.point = modelData; sure.open(); } }
            }
        }
    }
    Sheet {
        id: sure
        property var point
        title: point ? i18nd("orelune", "Go back to %1?", page.moment(point.time)) : ""
        text: i18nd("orelune", "The system and its apps return to how they were then, and the computer restarts. Your own files stay as they are, and you can undo this step. Save your work first.")
        accept: i18nd("orelune", "Go back and restart")
        onAccepted: Store.goBack(point.id)
    }
}
