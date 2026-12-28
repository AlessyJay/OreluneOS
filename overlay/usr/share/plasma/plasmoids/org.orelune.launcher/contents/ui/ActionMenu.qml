// The right-click menu of an app or file: the app's own actions, and keeping it in the favourites.
import QtQuick
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.plasmoid

Item {
    id: root

    required property PlasmoidItem launcher
    property var entries: []
    property var target: null

    function openFor(tile, model) {
        const favorites = launcher.favorites, id = tile.model.favoriteId;
        let list = [];
        if (favorites && id) {
            const known = favorites.isFavorite(id);
            list.push({ text: launcher.tr(known ? "Remove from Favorites" : "Add to Favorites"), icon: known ? "bookmark-remove" : "bookmark-new",
                        run: () => known ? favorites.removeFavorite(id) : favorites.addFavorite(id) });
        }
        if (tile.model.hasActionList) {
            const own = Array.from(tile.model.actionList ?? []);
            if (list.length && own.length) list.push({ type: "separator" });
            list = list.concat(own);
        }
        if (!list.length) return;
        target = { model: model, index: tile.index };
        entries = list;
        menu.visualParent = tile;
        menu.openRelative();
    }

    visible: false

    PlasmaExtras.Menu {
        id: menu
        placement: PlasmaExtras.Menu.BottomPosedLeftAlignedPopup
    }
    Instantiator {
        model: root.entries
        delegate: PlasmaExtras.MenuItem {
            required property var modelData
            text: modelData.text ?? ""
            icon: modelData.icon ?? null
            separator: modelData.type === "separator"
            section: modelData.type === "title"
            enabled: modelData.type !== "title" && (modelData.enabled ?? true)
            checkable: modelData.checkable ?? false
            checked: modelData.checked ?? false
            // shortcut: actions that open a further menu are left out, add them if an app ever needs one here
            visible: !modelData.subActions
            onClicked: {
                if (modelData.run) modelData.run();
                else if (root.target.model.trigger(root.target.index, modelData.actionId, modelData.actionArgument)) root.launcher.close();
            }
        }
        onObjectAdded: (index, object) => menu.addMenuItem(object)
        onObjectRemoved: (index, object) => menu.removeMenuItem(object)
    }
}
