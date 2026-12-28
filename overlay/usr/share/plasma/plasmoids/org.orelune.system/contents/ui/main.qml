// The moon at the left of the top bar: the menu for the computer itself, and the name of the app in use.
import QtQuick
import QtQuick.Layouts
import org.kde.coreaddons as KCoreAddons
import org.kde.kcmutils as KCM
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.plasma5support as P5Support
import org.kde.plasma.plasmoid
import org.kde.plasma.private.sessions as Sessions
import org.kde.taskmanager as TaskManager

PlasmoidItem {
    id: root

    function tr(text, domain = "orelune") {
        const own = i18nd("orelune", text);
        return own !== text || domain === "orelune" ? own : i18nd(domain, text);
    }

    // Opening a menu or a pop-up takes the focus from the window: its name stays while it can be seen
    property string app
    property var last
    function readApp() {
        const active = tasks.activeTask;
        if (active.valid) last = tasks.makePersistentModelIndex(active.row);
        const seen = last?.valid && !tasks.data(last, TaskManager.AbstractTasksModel.IsMinimized);
        app = seen ? tasks.data(last, TaskManager.AbstractTasksModel.AppName) ?? "" : "";
    }

    Plasmoid.icon: "orelune"
    toolTipMainText: ""
    toolTipSubText: ""
    preferredRepresentation: fullRepresentation

    TaskManager.TasksModel {
        id: tasks
        groupMode: TaskManager.TasksModel.GroupDisabled
        onActiveTaskChanged: root.readApp()
        onDataChanged: root.readApp()
        onRowsRemoved: root.readApp()
    }
    Sessions.SessionManagement { id: session }
    KCoreAddons.KUser { id: user }
    P5Support.DataSource {
        id: programs
        engine: "executable"
        onNewData: source => disconnectSource(source)
    }

    fullRepresentation: RowLayout {
        spacing: 0
        Layout.minimumWidth: implicitWidth
        Layout.maximumWidth: implicitWidth

        MouseArea {
            id: button
            Layout.fillHeight: true
            implicitWidth: Kirigami.Units.gridUnit * 2
            hoverEnabled: true
            activeFocusOnTab: true
            Accessible.role: Accessible.ButtonMenu
            Accessible.name: "OreluneOS"
            Accessible.onPressAction: menu.openRelative()
            Keys.onReturnPressed: menu.openRelative()
            Keys.onSpacePressed: menu.openRelative()
            onPressed: menu.openRelative()

            PlasmaExtras.Menu {
                id: menu
                visualParent: moon
                placement: PlasmaExtras.Menu.BottomPosedLeftAlignedPopup

                PlasmaExtras.MenuItem { text: root.tr("About This Computer"); onClicked: KCM.KCMLauncher.openInfoCenter("") }
                PlasmaExtras.MenuItem { separator: true }
                PlasmaExtras.MenuItem { text: root.tr("System Settings", "systemsettings"); onClicked: KCM.KCMLauncher.openSystemSettings("") }
                PlasmaExtras.MenuItem { text: root.tr("App Store"); onClicked: programs.connectSource("orelune-store") }
                PlasmaExtras.MenuItem { separator: true }
                PlasmaExtras.MenuItem { text: root.tr("Lock"); visible: session.canLock; onClicked: session.lock() }
                PlasmaExtras.MenuItem { text: root.tr("Sleep"); visible: session.canSuspend; onClicked: session.suspend() }
                PlasmaExtras.MenuItem { text: root.tr("Restart"); visible: session.canReboot; onClicked: session.requestReboot() }
                PlasmaExtras.MenuItem { text: root.tr("Shut Down"); visible: session.canShutdown; onClicked: session.requestShutdown() }
                PlasmaExtras.MenuItem { separator: true }
                PlasmaExtras.MenuItem { text: root.tr("Log Out {}").replace("{}", user.fullName || user.loginName); visible: session.canLogout; onClicked: session.requestLogout() }
            }

            Rectangle {
                anchors { fill: parent; margins: 3 }
                radius: 7
                color: Qt.alpha(Kirigami.Theme.textColor, button.containsMouse || button.activeFocus ? .14 : 0)
            }
            Kirigami.Icon {
                id: moon
                anchors.centerIn: parent
                width: Math.round(Kirigami.Units.gridUnit * 1.05)
                height: width
                source: "orelune-moon-full-symbolic"
            }
        }
        PC3.Label {
            Layout.maximumWidth: Kirigami.Units.gridUnit * 14
            leftPadding: Kirigami.Units.smallSpacing
            rightPadding: Kirigami.Units.largeSpacing
            visible: text
            text: root.app
            textFormat: Text.PlainText
            elide: Text.ElideRight
            font.weight: Font.Bold
        }
    }
}
