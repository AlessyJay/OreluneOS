// What a search or a category holds, and the filters
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import Orelune.Backend

Item {
    id: page

    property string category
    property string text
    property string kind
    property var chosen: ({}) // filters set by hand
    readonly property int margin: Kirigami.Units.gridUnit * 1.5
    readonly property var kinds: Words.category(category)?.kinds ?? []
    signal opened(App app)

    function set(key, value) {
        const next = Object.assign({}, chosen);
        if (value) next[key] = value; else delete next[key];
        chosen = next;
    }

    Results {
        id: results
        text: page.text
        filter: Object.assign({}, page.chosen, page.category ? { category: page.category } : {}, page.kind ? { kind: page.kind } : {})
        onAsked: list.positionViewAtBeginning()
    }

    GridView {
        id: list
        anchors { fill: parent; leftMargin: page.margin - Kirigami.Units.largeSpacing; rightMargin: Kirigami.Units.smallSpacing }
        readonly property int columns: Math.max(1, Math.floor((width - Kirigami.Units.gridUnit) / (Kirigami.Units.gridUnit * 19)))
        cellWidth: Math.floor((width - Kirigami.Units.gridUnit * 1.2) / columns)
        cellHeight: Math.round(Kirigami.Units.gridUnit * 4.7)
        model: results
        reuseItems: true
        clip: true
        cacheBuffer: 600
        bottomMargin: page.margin
        boundsBehavior: Flickable.StopAtBounds
        // The header grows once the answer is there: stay at the top if we were there
        property real start: 0
        onOriginYChanged: { if (contentY <= start + 1) contentY = originY; start = originY; }
        QQC2.ScrollBar.vertical: Bar {}
        Kirigami.WheelHandler { target: list }
        delegate: AppRow { width: list.cellWidth - Kirigami.Units.smallSpacing; onOpened: app => page.opened(app) }

        header: ColumnLayout {
            id: head
            width: list.width - Kirigami.Units.gridUnit * 1.2
            spacing: Kirigami.Units.largeSpacing * 1.4

            Heading {
                Layout.topMargin: page.margin
                Layout.leftMargin: Kirigami.Units.largeSpacing
                text: page.category ? Words.category(page.category).name : i18nd("orelune", "Results for “%1”", page.text.trim())
            }
            Flow { // the kinds within a category
                visible: page.kinds.length > 0
                Layout.fillWidth: true
                Layout.leftMargin: Kirigami.Units.largeSpacing
                spacing: Kirigami.Units.smallSpacing * 1.5
                Repeater {
                    model: [{ id: "", name: i18nd("orelune", "All") }].concat(page.kinds)
                    delegate: Chip { required property var modelData; text: modelData.name; on: page.kind === modelData.id; onClicked: page.kind = modelData.id }
                }
            }
            ColumnLayout { // for a program that isn't made for Linux
                visible: results.instead !== ""
                Layout.fillWidth: true
                Layout.leftMargin: Kirigami.Units.largeSpacing
                spacing: 0
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: swap.implicitHeight + Kirigami.Units.gridUnit * 1.4
                    radius: 18
                    color: Qt.alpha(Kirigami.Theme.highlightColor, .12)
                    ColumnLayout {
                        id: swap
                        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: Kirigami.Units.gridUnit * .5 }
                        spacing: 0
                        QQC2.Label { Layout.fillWidth: true; Layout.margins: Kirigami.Units.largeSpacing; Layout.bottomMargin: Kirigami.Units.smallSpacing; wrapMode: Text.Wrap; font.weight: Font.DemiBold; text: i18nd("orelune", "%1 isn't made for Linux. These do the same job:", results.instead) }
                        GridLayout {
                            Layout.fillWidth: true
                            columns: Math.max(1, Math.min(results.replacements.length, Math.floor(swap.width / (Kirigami.Units.gridUnit * 17))))
                            uniformCellWidths: true
                            Repeater { model: results.replacements; AppRow { required property App modelData; app: modelData; Layout.fillWidth: true; Layout.preferredWidth: 1; onOpened: app => page.opened(app) } }
                        }
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: Kirigami.Units.largeSpacing
                Layout.bottomMargin: Kirigami.Units.smallSpacing
                spacing: Kirigami.Units.largeSpacing
                Flow {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignTop
                    spacing: Kirigami.Units.smallSpacing * 1.5
                    // What the words of the search were taken for
                    Repeater {
                        model: Object.keys(results.understood).filter(key => !(key in page.chosen))
                        delegate: Chip { required property string modelData; on: true; removable: true; symbol: "sparkle"; text: Words.filterName(modelData, results.understood[modelData]); onClicked: results.take(modelData) }
                    }
                    Repeater {
                        model: Words.choices.filter(one => page.chosen[one.key] !== undefined)
                        delegate: Chip { required property var modelData; on: true; removable: true; text: Words.filterName(modelData.key, page.chosen[modelData.key]); onClicked: page.set(modelData.key, 0) }
                    }
                    Repeater {
                        model: Words.switches.filter(one => !(one.key in results.understood) || one.key in page.chosen)
                        delegate: Chip { required property var modelData; symbol: modelData.symbol; text: modelData.name; on: page.chosen[modelData.key] === true; onClicked: page.set(modelData.key, !on) }
                    }
                    Repeater {
                        model: Words.choices.filter(one => page.chosen[one.key] === undefined && !(one.key in results.understood))
                        delegate: Chip {
                            id: choice
                            required property var modelData
                            text: modelData.name
                            opens: true
                            onClicked: menu.popup(choice, 0, height + 4)
                            QQC2.Menu {
                                id: menu
                                Repeater { model: choice.modelData.values; QQC2.MenuItem { required property var modelData; text: modelData.name; onTriggered: page.set(choice.modelData.key, modelData.value) } }
                            }
                        }
                    }
                }
                Chip {
                    id: order
                    Layout.alignment: Qt.AlignTop
                    readonly property string current: results.sort || (page.text.trim() ? "match" : "popular")
                    symbol: "filter"
                    opens: true
                    text: Words.orders.find(one => one.id === current).name
                    Accessible.name: i18nd("orelune", "Order: %1", text)
                    onClicked: orders.popup(order, 0, height + 4)
                    QQC2.Menu {
                        id: orders
                        Repeater {
                            model: Words.orders.filter(one => one.id !== "match" || page.text.trim())
                            QQC2.MenuItem { required property var modelData; checkable: true; autoExclusive: true; checked: order.current === modelData.id; text: modelData.name; onTriggered: results.sort = modelData.id }
                        }
                    }
                }
            }
            QQC2.Label { Layout.leftMargin: Kirigami.Units.largeSpacing; visible: results.count > 0; opacity: .65; text: i18nd("orelune", "Apps: %1", results.count.toLocaleString(Qt.locale(), "f", 0)) }
        }

        footer: ColumnLayout { // nothing fits
            visible: results.count === 0 && results.instead === ""
            width: list.width
            height: visible ? implicitHeight : 0
            spacing: Kirigami.Units.largeSpacing
            Symbol { Layout.topMargin: Kirigami.Units.gridUnit * 3; Layout.alignment: Qt.AlignHCenter; symbol: "moon"; opacity: .4; implicitWidth: Kirigami.Units.gridUnit * 3 }
            QQC2.Label { Layout.alignment: Qt.AlignHCenter; text: i18nd("orelune", "Nothing fits all of this"); font.weight: Font.DemiBold }
            QQC2.Label { Layout.alignment: Qt.AlignHCenter; opacity: .75; text: Object.keys(page.chosen).length ? i18nd("orelune", "Fewer filters find more.") : i18nd("orelune", "Try a word for what it should do, such as “photo editor”.") }
            Pill { Layout.alignment: Qt.AlignHCenter; visible: Object.keys(page.chosen).length > 0; text: i18nd("orelune", "Remove all filters"); onClicked: page.chosen = {} }
        }
    }
}
