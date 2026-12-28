// What protects this computer, and where each of it is changed
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3
import org.kde.plasma.plasmoid

Page {
    id: page

    required property var centre
    readonly property int off: Plasmoid.protections.filter(one => !one.on).length
    signal settings(string module)

    // module: where System Settings changes it. fixed: why it can't be changed there
    readonly property var kinds: ({
        encryption: { symbol: "lock", name: centre.tr("Disk encryption"), on: centre.tr("Your files can't be read without your password"),
                      off: centre.tr("Files can be read by whoever takes the disk. It can only be turned on when installing.") },
        firewall: { symbol: "shield", name: centre.tr("Firewall"), on: centre.tr("Other computers can't connect to this one"), off: centre.tr("Other computers can connect to this one"), module: "kcm_firewall" },
        updates: { symbol: "restart", name: centre.tr("Automatic security updates"), on: centre.tr("Installed in the background"), off: centre.tr("Security updates wait for you"), module: "store" },
        secureboot: { symbol: "check", name: "Secure Boot", on: centre.tr("Only a genuine system can start"), off: centre.tr("It can be turned on in the computer's own setup") },
        screenlock: { symbol: "moon", name: centre.tr("Automatic screen lock"), on: "", off: centre.tr("Anyone can use this computer when you walk away"), module: "kcm_screenlocker" }
    })
    function explain(one) {
        const kind = kinds[one.id];
        if (one.id === "screenlock" && one.on) return centre.tr("After {} minutes").replace("{}", one.detail);
        if (one.id === "updates" && one.on && one.detail)
            return one.detail === "restart" ? centre.tr("Restart to finish an update") : centre.tr("Last checked: {}").replace("{}", one.detail);
        return one.on ? kind.on : kind.off;
    }

    title: centre.tr("Security")
    rows: 0 // short enough for the height that the panel has anyway

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: head.implicitHeight + Kirigami.Units.gridUnit * 1.4
        radius: 16
        color: Qt.alpha(page.off ? Kirigami.Theme.neutralTextColor : Kirigami.Theme.positiveTextColor, .14)
        RowLayout {
            id: head
            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: Kirigami.Units.gridUnit * .8 }
            spacing: Kirigami.Units.gridUnit * .7
            Kirigami.Icon {
                implicitWidth: Kirigami.Units.gridUnit * 2
                implicitHeight: implicitWidth
                source: page.off ? "orelune-shield-warning-symbolic" : "orelune-shield-symbolic"
                isMask: true
                color: page.off ? Kirigami.Theme.neutralTextColor : Kirigami.Theme.positiveTextColor
            }
            PC3.Label {
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                font.weight: Font.DemiBold
                text: page.off ? page.centre.tr("Protections that are off: {}").replace("{}", page.off) : page.centre.tr("All protections are on")
            }
        }
    }
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: list.implicitHeight + Kirigami.Units.largeSpacing
        radius: 16
        color: Qt.alpha(Kirigami.Theme.textColor, .06)

        ColumnLayout {
            id: list
            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: Kirigami.Units.smallSpacing }
            spacing: 0
            Repeater {
                model: Plasmoid.protections
                delegate: PC3.AbstractButton {
                    id: row
                    required property var modelData
                    readonly property var kind: page.kinds[modelData.id]
                    Layout.fillWidth: true
                    padding: Kirigami.Units.largeSpacing
                    focusPolicy: kind.module ? Qt.StrongFocus : Qt.NoFocus
                    Accessible.name: kind.name
                    Accessible.description: state.text + ", " + detail.text
                    onClicked: if (kind.module) page.settings(kind.module)
                    Keys.onReturnPressed: clicked()
                    background: Rectangle {
                        radius: 12
                        color: Qt.alpha(Kirigami.Theme.textColor, row.kind.module && row.hovered ? .07 : 0)
                        border { width: row.visualFocus ? 2 : 0; color: Kirigami.Theme.highlightColor }
                    }
                    contentItem: RowLayout {
                        spacing: Kirigami.Units.largeSpacing
                        Kirigami.Icon { implicitWidth: Math.round(Kirigami.Units.gridUnit * 1.1); implicitHeight: implicitWidth; source: `orelune-${row.kind.symbol}-symbolic` }
                        ColumnLayout {
                            spacing: 0
                            PC3.Label { Layout.fillWidth: true; text: row.kind.name; font.weight: Font.DemiBold; elide: Text.ElideRight }
                            PC3.Label { id: detail; Layout.fillWidth: true; text: page.explain(row.modelData); wrapMode: Text.Wrap; font: Kirigami.Theme.smallFont; opacity: .75 }
                        }
                        PC3.Label {
                            id: state
                            text: page.centre.tr(row.modelData.on ? "On" : "Off")
                            font.weight: Font.DemiBold
                            color: row.modelData.on ? Kirigami.Theme.positiveTextColor : Kirigami.Theme.neutralTextColor
                        }
                        Kirigami.Icon { source: "orelune-next-symbolic"; implicitWidth: 14; implicitHeight: 14; opacity: row.kind.module ? .5 : 0 }
                    }
                }
            }
        }
    }
}
