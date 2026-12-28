// All apps: a panel in the middle of the screen with a search field and a grid.
// Its words come from KDE's translations, and before that from ours in po/, for languages where KDE lacks them.
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.plasma.private.kicker as Kicker

PlasmoidItem {
    id: root

    property int page: 0            // 0 favourites, 1 all apps, 2 recent files
    readonly property var favorites: rootModel.favoritesModel

    function tr(text, domain = "plasma_applet_org.kde.plasma.kickoff") {
        const own = i18nd("orelune", text);
        return own !== text ? own : i18nd(domain, text);
    }

    function close() { panel.visible = false; }
    function toggle() {
        if (!panel.visible) full.show(0);
        panel.visible = !panel.visible;
    }

    Plasmoid.icon: "orelune-apps"
    toolTipMainText: tr("Apps", "orelune")
    toolTipSubText: ""
    activationTogglesExpanded: false
    preferredRepresentation: fullRepresentation
    fullRepresentation: MouseArea {
        id: button
        property bool wasOpen
        hoverEnabled: true
        Accessible.role: Accessible.Button
        Accessible.name: root.toolTipMainText
        Accessible.onPressAction: root.toggle()
        onPressed: wasOpen = panel.visible
        onClicked: if (!wasOpen) root.toggle()
        Kirigami.Icon {
            // As much air as the apps next to it have (TASK_GAP in theme/plasma-style.py, less the margin of the panel)
            anchors { fill: parent; margins: Math.max(0, Math.min(9, (Math.min(button.width, button.height) - Kirigami.Units.iconSizes.small) / 2)) }
            source: Plasmoid.icon
            active: button.containsMouse
            scale: button.pressed ? .9 : 1
            Behavior on scale { NumberAnimation { duration: Kirigami.Units.shortDuration; easing.type: Easing.OutCubic } }
        }
        PlasmaCore.ToolTipArea { anchors.fill: parent; mainText: root.toolTipMainText }
    }
    Connections {
        target: Plasmoid
        function onActivated() { root.toggle(); }
    }

    Kicker.RootModel {
        id: rootModel
        autoPopulate: false
        appletInterface: root
        flat: true
        sorted: true
        showSeparators: false
        showTopLevelItems: false
        showAllApps: true
        showAllAppsCategorized: false
        showRecentApps: false
        showRecentDocs: false
        showPowerSession: false
        showFavoritesPlaceholder: false
        Component.onCompleted: {
            favoritesModel.initForClient("org.orelune.launcher.favorites");
            if (!Plasmoid.configuration.favoritesSet) {
                if (favoritesModel.count < 1) {
                    favoritesModel.portOldFavorites(["preferred://browser", "org.kde.dolphin.desktop", "libreoffice-writer.desktop",
                        "libreoffice-calc.desktop", "libreoffice-impress.desktop", "org.kde.gwenview.desktop", "org.kde.haruna.desktop",
                        "org.kde.elisa.desktop", "org.kde.kcalc.desktop", "org.kde.kate.desktop", "org.orelune.store.desktop", "systemsettings.desktop"]);
                }
                Plasmoid.configuration.favoritesSet = true;
            }
            refresh();
        }
    }
    Kicker.RunnerModel {
        id: runner
        appletInterface: root
        mergeResults: true
        favoritesModel: root.favorites
    }
    Kicker.RecentUsageModel {
        id: recentFiles
        favoritesModel: root.favorites
        shownItems: Kicker.RecentUsageModel.OnlyDocs
    }

    PlasmaCore.Dialog {
        id: panel

        readonly property rect screen: root.screenGeometry
        location: PlasmaCore.Types.Floating
        type: PlasmaCore.Dialog.PopupMenu
        flags: Qt.WindowStaysOnTopHint
        hideOnWindowDeactivate: true
        x: screen.x + Math.round((screen.width - width) / 2)
        y: screen.y + Math.round((screen.height - height) * .42)

        mainItem: FocusScope {
            id: full

            readonly property bool searching: search.text.length > 0
            readonly property real cell: Kirigami.Units.gridUnit * 6.6

            width: Math.min(cell * 6 + Kirigami.Units.gridUnit * 2, panel.screen.width * .92)
            height: Math.min(cell * 3 + Kirigami.Units.gridUnit * 6.4, panel.screen.height * .74)

            function open(index) {
                if (index >= 0 && grid.model?.trigger(index, "", null)) root.close();
            }
            function show(page) {
                root.page = page;
                search.clear();
                grid.currentIndex = page === 0 ? 0 : -1;
                grid.positionViewAtBeginning();
                search.forceActiveFocus();
            }

            Keys.onEscapePressed: searching ? search.clear() : root.close()

            ColumnLayout {
                anchors { fill: parent; margins: Kirigami.Units.gridUnit * .8 }
                spacing: Kirigami.Units.gridUnit * .7

                PC3.TextField {
                    id: search
                    Layout.fillWidth: true
                    Layout.preferredHeight: Kirigami.Units.gridUnit * 2.5
                    focus: true
                    font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.25
                    leftPadding: Kirigami.Units.gridUnit * 2.5
                    rightPadding: Kirigami.Units.gridUnit
                    placeholderText: root.tr("Search…", "plasma_applet_org.kde.plasma.appmenu")
                    Accessible.name: placeholderText
                    background: Rectangle {
                        radius: 14
                        color: Qt.alpha(Kirigami.Theme.textColor, .07)
                        Kirigami.Icon {
                            anchors { left: parent.left; leftMargin: Kirigami.Units.gridUnit * .8; verticalCenter: parent.verticalCenter }
                            width: Math.round(Kirigami.Units.gridUnit * 1.1)
                            height: width
                            source: "orelune-search-symbolic"
                            opacity: .75
                        }
                    }
                    onTextChanged: runner.query = text
                    onAccepted: full.open(Math.max(0, grid.currentIndex))
                    Keys.onPressed: event => {
                        const sideways = event.key === Qt.Key_Left || event.key === Qt.Key_Right;
                        if (event.key === Qt.Key_Down) grid.currentIndex < 0 ? grid.currentIndex = 0 : grid.moveCurrentIndexDown();
                        else if (event.key === Qt.Key_Up) grid.moveCurrentIndexUp();
                        else if (sideways && !full.searching) event.key === Qt.Key_Left ? grid.moveCurrentIndexLeft() : grid.moveCurrentIndexRight();
                        else if (event.key === Qt.Key_Menu && grid.currentItem) grid.currentItem.openMenu();
                        else return;
                        event.accepted = true;
                    }
                }

                Row {
                    spacing: Kirigami.Units.smallSpacing
                    visible: !full.searching
                    Repeater {
                        model: [root.tr("Favorites", "libkicker"), root.tr("All Applications", "libkicker"), root.tr("Recent Files", "libkicker")]
                        delegate: PC3.AbstractButton {
                            id: tab
                            required property string modelData
                            required property int index
                            checked: root.page === index
                            padding: Kirigami.Units.smallSpacing * 1.5
                            leftPadding: Kirigami.Units.gridUnit * .8
                            rightPadding: leftPadding
                            Accessible.role: Accessible.PageTab
                            Accessible.name: modelData
                            onClicked: full.show(index)
                            Keys.onReturnPressed: clicked()
                            background: Rectangle {
                                radius: height / 2
                                color: Qt.alpha(Kirigami.Theme.textColor, tab.checked ? .14 : tab.hovered ? .07 : 0)
                                border { width: tab.visualFocus ? 2 : 0; color: Kirigami.Theme.highlightColor }
                            }
                            contentItem: PC3.Label { text: tab.modelData; font.weight: tab.checked ? Font.DemiBold : Font.Medium; opacity: tab.checked ? 1 : .75 }
                        }
                    }
                }

                PC3.ScrollView {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    PC3.ScrollBar.horizontal.policy: PC3.ScrollBar.AlwaysOff

                    GridView {
                        id: grid
                        // Files and search results have long names: show them as lines, apps as tiles
                        readonly property bool lines: full.searching || root.page === 2
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        cellWidth: lines ? width : Math.floor(width / Math.max(1, Math.floor(width / full.cell)))
                        cellHeight: lines ? Kirigami.Units.gridUnit * 2.8 : full.cell
                        // Reading count here renews the results when it changes
                        model: full.searching ? (runner.count ? runner.modelForRow(0) : null)
                             : root.page === 0 ? root.favorites : root.page === 1 ? (rootModel.count ? rootModel.modelForRow(0) : null) : recentFiles
                        currentIndex: 0
                        highlightMoveDuration: 0
                        onCountChanged: if (full.searching) currentIndex = 0

                        delegate: Item {
                            id: tile

                            required property var model
                            required property int index
                            readonly property bool current: GridView.isCurrentItem

                            function openMenu() { actions.openFor(tile, grid.model) }

                            width: grid.cellWidth
                            height: grid.cellHeight
                            Accessible.role: Accessible.Button
                            Accessible.name: model.display ?? ""
                            Accessible.onPressAction: full.open(index)

                            Rectangle {
                                anchors.fill: parent
                                anchors.margins: Kirigami.Units.smallSpacing / 2
                                radius: 14
                                color: Qt.alpha(Kirigami.Theme.textColor, tile.current ? .13 : .07)
                                visible: tile.current || mouse.containsMouse
                            }
                            GridLayout {
                                anchors.fill: parent
                                anchors.margins: Kirigami.Units.largeSpacing
                                columns: grid.lines ? 2 : 1
                                rowSpacing: Kirigami.Units.smallSpacing
                                columnSpacing: Kirigami.Units.largeSpacing
                                Kirigami.Icon {
                                    Layout.alignment: grid.lines ? Qt.AlignVCenter : Qt.AlignHCenter | Qt.AlignBottom
                                    Layout.preferredWidth: grid.lines ? Kirigami.Units.iconSizes.medium : Kirigami.Units.gridUnit * 3.4
                                    Layout.preferredHeight: Layout.preferredWidth
                                    source: tile.model.decoration
                                    animated: false
                                }
                                PC3.Label {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    text: tile.model.display ?? ""
                                    textFormat: Text.PlainText
                                    horizontalAlignment: grid.lines ? Text.AlignLeft : Text.AlignHCenter
                                    verticalAlignment: grid.lines ? Text.AlignVCenter : Text.AlignTop
                                    wrapMode: grid.lines ? Text.NoWrap : Text.Wrap
                                    maximumLineCount: grid.lines ? 1 : 2
                                    elide: Text.ElideRight
                                }
                            }
                            MouseArea {
                                id: mouse
                                anchors.fill: parent
                                hoverEnabled: true
                                acceptedButtons: Qt.LeftButton | Qt.RightButton
                                onClicked: event => event.button === Qt.RightButton ? tile.openMenu() : full.open(tile.index)
                            }
                        }

                        PC3.Label {
                            anchors.centerIn: parent
                            visible: grid.count === 0
                            opacity: .7
                            text: full.searching ? root.tr("No matches", "klipper") : ""
                        }
                    }
                }
            }

            ActionMenu { id: actions; launcher: root }
        }
    }
}
