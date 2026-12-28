// The trash at the end of the dock. KDE's own one is a plain outline in panels.
import QtQml
import QtQuick
import org.kde.draganddrop as DragDrop
import org.kde.kirigami as Kirigami
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.private.desktopcontainment.folder as Folder

PlasmoidItem {
    id: root

    function tr(text) {
        const own = i18nd("orelune", text);
        return own !== text ? own : i18nd("plasma_applet_org.kde.plasma.trash", text);
    }

    Plasmoid.icon: files.count > 0 ? "user-trash-full" : "user-trash"
    toolTipMainText: tr("Trash")
    toolTipSubText: ""
    preferredRepresentation: fullRepresentation

    Folder.FolderModel { id: trash; url: "trash:/" }
    Instantiator { id: files; model: trash; delegate: QtObject {} } // the model itself has no count

    Plasmoid.contextualActions: [
        PlasmaCore.Action {
            text: root.tr("Empty Trash")
            icon.name: "trash-empty-symbolic"
            enabled: files.count > 0
            onTriggered: trash.action("emptyTrash").trigger()
        }
    ]

    fullRepresentation: MouseArea {
        id: area
        property bool dropping
        hoverEnabled: true
        activeFocusOnTab: true
        Accessible.role: Accessible.Button
        Accessible.name: root.toolTipMainText
        Accessible.onPressAction: Qt.openUrlExternally("trash:/")
        Keys.onReturnPressed: Qt.openUrlExternally("trash:/")
        onClicked: Qt.openUrlExternally("trash:/")

        DragDrop.DropArea {
            anchors.fill: parent
            preventStealing: true
            onDragEnter: event => area.dropping = event.mimeData.hasUrls
            onDragLeave: area.dropping = false
            onDrop: event => { area.dropping = false; trash.drop(area, event, -1); }
        }
        Kirigami.Icon {
            // As much air as the apps next to it have (TASK_GAP in theme/plasma-style.py, less the margin of the panel)
            anchors { fill: parent; margins: Math.max(0, Math.min(9, (Math.min(area.width, area.height) - Kirigami.Units.iconSizes.small) / 2)) }
            source: Plasmoid.icon
            active: area.containsMouse || area.dropping
            scale: area.dropping ? 1.12 : area.pressed ? .9 : 1
            Behavior on scale { NumberAnimation { duration: Kirigami.Units.shortDuration; easing.type: Easing.OutCubic } }
        }
        PlasmaCore.ToolTipArea { anchors.fill: parent; mainText: root.toolTipMainText }
    }
}
