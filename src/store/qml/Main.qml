import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import Orelune.Backend

QQC2.ApplicationWindow {
    id: window

    property string place: "home" // home, a category's id, installed or updates
    readonly property int unit: Kirigami.Units.gridUnit

    width: Math.min(unit * 68, Screen.desktopAvailableWidth * .92)
    height: Math.min(unit * 43, Screen.desktopAvailableHeight * .9)
    minimumWidth: unit * 44
    minimumHeight: unit * 28
    visible: true
    title: i18nd("orelune", "App Store")
    color: Kirigami.Theme.backgroundColor

    function go(where) {
        search.clear();
        place = where;
        stack.root();
    }
    function look(text) {
        search.text = text;
        search.forceActiveFocus();
    }
    function open(app) {
        if (stack.currentItem?.app !== app) stack.push(appPage, { app: app });
    }
    function askRemoval(app) { Store.askRemoval(app); }

    Connections {
        target: Store
        function onLoaded() { stack.root(); }
        function onShowApp(app) { window.open(app); }
        function onShowPage(page, text) { if (page === "search") window.look(text); else window.go(page); }
        function onShowLocal(file) { local.show(file); }
        function onRemovalKnown(app, others) { removal.app = app; removal.others = others; removal.open(); }
        function onMessage(text) { toast.show(text); }
        function onLocalDone(error) {
            local.busy = false;
            toast.show(error === "" ? i18nd("orelune", "It is installed. You find it in the app menu.") : error === "cancelled" ? "" : error);
        }
    }
    Shortcut { sequences: [StandardKey.Find]; onActivated: { search.forceActiveFocus(); search.selectAll(); } }
    Shortcut { sequences: [StandardKey.Back, "Alt+Left"]; onActivated: stack.back() }
    Shortcut { sequences: [StandardKey.Quit]; onActivated: window.close() }

    RowLayout {
        anchors.fill: parent
        spacing: 0

        Rectangle {
            Layout.fillHeight: true
            Layout.preferredWidth: window.unit * 13
            color: Qt.alpha(Kirigami.Theme.textColor, .035)

            ColumnLayout {
                anchors { fill: parent; margins: Math.round(window.unit * .7) }
                spacing: 2

                QQC2.TextField {
                    id: search
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.round(window.unit * 1.9)
                    Layout.bottomMargin: Kirigami.Units.largeSpacing
                    leftPadding: window.unit * 1.8
                    rightPadding: window.unit * 1.6
                    focus: true
                    placeholderText: i18nd("orelune", "Search")
                    Accessible.role: Accessible.EditableText
                    Accessible.name: i18nd("orelune", "Search")
                    background: Rectangle {
                        radius: height / 2
                        color: Qt.alpha(Kirigami.Theme.textColor, .08)
                        border { width: search.activeFocus ? 2 : 0; color: Kirigami.Theme.highlightColor }
                    }
                    onTextChanged: if ((text.trim() !== "") !== (stack.shown === "search") || stack.depth > 1) stack.root()
                    Keys.onEscapePressed: clear()
                    Keys.onDownPressed: nextItemInFocusChain().forceActiveFocus()
                    Symbol { anchors { left: parent.left; leftMargin: window.unit * .6; verticalCenter: parent.verticalCenter } symbol: "search"; opacity: .7; width: Math.round(window.unit * .85); height: width }
                    QQC2.AbstractButton {
                        visible: search.text
                        anchors { right: parent.right; rightMargin: window.unit * .35; verticalCenter: parent.verticalCenter }
                        width: Math.round(window.unit * 1.2)
                        height: width
                        focusPolicy: Qt.NoFocus
                        Accessible.name: i18nd("orelune", "Clear the search")
                        onClicked: search.clear()
                        contentItem: Item { Symbol { anchors.centerIn: parent; symbol: "close"; opacity: .7; width: Math.round(window.unit * .7); height: width } }
                    }
                }

                Repeater {
                    model: [{ id: "home", symbol: "store", name: i18nd("orelune", "Discover") }, null].concat(Words.categories,
                        [null, { id: "installed", symbol: "apps", name: i18nd("orelune", "Installed") }, { id: "updates", symbol: "restart", name: i18nd("orelune", "Updates") }])
                    delegate: Loader {
                        required property var modelData
                        Layout.fillWidth: true
                        sourceComponent: modelData ? entry : gap
                        Component { id: gap; Item { implicitHeight: Kirigami.Units.largeSpacing * 1.5 } }
                        Component {
                            id: entry
                            QQC2.AbstractButton {
                                id: button
                                readonly property bool current: stack.shown === modelData.id && stack.depth === 1
                                readonly property color ink: current ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor
                                implicitHeight: Math.round(window.unit * 1.75)
                                leftPadding: Math.round(window.unit * .55)
                                rightPadding: leftPadding
                                focusPolicy: Qt.StrongFocus
                                Accessible.name: modelData.name
                                onClicked: window.go(modelData.id)
                                Keys.onReturnPressed: clicked()
                                background: Rectangle {
                                    radius: 10
                                    color: button.current ? Kirigami.Theme.highlightColor : Qt.alpha(Kirigami.Theme.textColor, button.hovered ? .07 : 0)
                                    border { width: button.visualFocus ? 2 : 0; color: button.current ? Kirigami.Theme.textColor : Kirigami.Theme.highlightColor }
                                }
                                contentItem: RowLayout {
                                    spacing: Kirigami.Units.largeSpacing
                                    Symbol { symbol: modelData.symbol; color: button.ink; opacity: button.current ? 1 : .8 }
                                    QQC2.Label { Layout.fillWidth: true; text: modelData.name; color: button.ink; elide: Text.ElideRight; font.weight: button.current ? Font.DemiBold : Font.Normal }
                                    Rectangle {
                                        visible: modelData.id === "updates" && Store.updateCount > 0
                                        implicitHeight: Math.round(window.unit * 1.05)
                                        implicitWidth: Math.max(implicitHeight, number.implicitWidth + Kirigami.Units.largeSpacing)
                                        radius: height / 2
                                        color: button.current ? Qt.alpha(button.ink, .25) : Kirigami.Theme.highlightColor
                                        QQC2.Label { id: number; anchors.centerIn: parent; text: Store.updateCount; color: Kirigami.Theme.highlightedTextColor; font.pointSize: Kirigami.Theme.smallFont.pointSize; font.weight: Font.Bold }
                                    }
                                }
                            }
                        }
                    }
                }
                Item { Layout.fillHeight: true }
            }
        }

        QQC2.StackView {
            id: stack

            property string shown: "" // what lies at the bottom
            function root() {
                if (!Store.ready) return;
                const wanted = search.text.trim() ? "search" : window.place;
                if (depth > 1) pop(null, QQC2.StackView.Immediate);
                if (wanted === shown) return;
                shown = wanted;
                const page = wanted === "home" ? homePage : wanted === "installed" ? installedPage : wanted === "updates" ? updatesPage : resultsPage;
                replace(null, page, page === resultsPage ? { category: wanted === "search" ? "" : wanted } : {}, QQC2.StackView.Immediate);
            }
            function back() { if (depth > 1) pop(); }

            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            visible: Store.ready
            pushEnter: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Kirigami.Units.longDuration } }
            pushExit: Transition { NumberAnimation { property: "opacity"; to: 0; duration: Kirigami.Units.shortDuration } }
            popEnter: pushEnter
            popExit: pushExit
        }
        ColumnLayout {
            visible: !Store.ready
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: Kirigami.Units.largeSpacing
            Item { Layout.fillHeight: true }
            QQC2.BusyIndicator { Layout.alignment: Qt.AlignHCenter }
            QQC2.Label { Layout.alignment: Qt.AlignHCenter; text: i18nd("orelune", "Opening the store"); opacity: .75 }
            QQC2.Label { Layout.alignment: Qt.AlignHCenter; visible: slow.passed; text: i18nd("orelune", "The first time takes a little longer"); opacity: .6 }
            Timer { id: slow; property bool passed; interval: 5000; running: !Store.ready; onTriggered: passed = true }
            Item { Layout.fillHeight: true }
        }
    }

    Component { id: homePage; HomePage { onOpened: app => window.open(app); onGo: where => window.go(where); onLook: text => window.look(text) } }
    Component { id: resultsPage; ResultsPage { text: category ? "" : search.text; onOpened: app => window.open(app) } }
    Component { id: installedPage; InstalledPage { onOpened: app => window.open(app) } }
    Component { id: updatesPage; UpdatesPage { onOpened: app => window.open(app) } }
    Component { id: appPage; AppPage { onBack: stack.back(); onRemove: window.askRemoval(app) } }

    Sheet {
        id: removal
        property App app
        property var others: []
        title: app ? i18nd("orelune", "Remove %1?", app.name) : ""
        text: others.length ? i18nd("orelune", "These parts of the system need it and would be removed as well: %1", others.join(", ")) : ""
        accept: i18nd("orelune", "Remove")
        look: "danger"
        onOpened: data_.checked = false
        onAccepted: Store.remove(app, data_.checked)
        QQC2.CheckBox { id: data_; visible: removal.app?.offers[removal.app.chosen]?.flathub === true; text: i18nd("orelune", "Also delete its settings and data") }
    }
    Sheet {
        id: local
        property url file
        property bool busy
        property var info: ({})
        function show(which) {
            file = which;
            info = Store.localPackage(which);
            if (info.name) open(); else toast.show(i18nd("orelune", "This file can't be installed: it is damaged or not an app."));
        }
        title: i18nd("orelune", "Install %1?", info.name ?? "")
        text: `${info.summary ?? ""}\n${i18nd("orelune", "Version %1, by %2", info.version ?? "", info.maker ?? "")}\n\n` + i18nd("orelune", "This file doesn't come from the store, so nobody has checked it. Only install it if you trust the place where you got it.")
        accept: i18nd("orelune", "Install")
        onAccepted: { busy = true; Store.installLocal(file); toast.show(i18nd("orelune", "Installing")); }
    }
    Rectangle {
        id: toast
        function show(text) { if (text) { words.text = text; opacity = 1; hide.restart(); } }
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: window.unit * 1.2 }
        width: Math.min(words.implicitWidth + window.unit * 2, parent.width - window.unit * 4)
        height: words.implicitHeight + window.unit
        radius: Math.min(height / 2, 18)
        color: Kirigami.Theme.textColor
        opacity: 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: Kirigami.Units.longDuration } }
        Timer { id: hide; interval: 7000; running: false; onTriggered: toast.opacity = 0 }
        QQC2.Label { id: words; anchors { fill: parent; margins: window.unit * .5; leftMargin: window.unit; rightMargin: window.unit } color: Kirigami.Theme.backgroundColor; wrapMode: Text.Wrap; textFormat: Text.PlainText; verticalAlignment: Text.AlignVCenter; Accessible.role: Accessible.AlertMessage }
        TapHandler { onTapped: toast.opacity = 0 }
    }
}
