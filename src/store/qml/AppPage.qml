import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import Orelune.Backend

Scroll {
    id: page

    required property App app
    readonly property var offer: app.offers[app.chosen]
    readonly property var about: { app.chosen; return app.details(); }
    readonly property int unit: Kirigami.Units.gridUnit
    readonly property bool wide: width > unit * 46
    signal back
    signal remove

    component Fact: ColumnLayout {
        property string name
        property string value
        property string symbol
        visible: value
        spacing: 1
        Row {
            Layout.alignment: Qt.AlignHCenter
            spacing: Kirigami.Units.smallSpacing
            QQC2.Label { text: value; font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.2; font.weight: Font.DemiBold; anchors.verticalCenter: parent.verticalCenter }
            Symbol { visible: symbol; symbol: parent.parent.symbol; width: Math.round(page.unit * .8); height: width; anchors.verticalCenter: parent.verticalCenter }
        }
        QQC2.Label { Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; text: name; elide: Text.ElideRight; font: Kirigami.Theme.smallFont; opacity: .7 }
    }
    component Paper: QQC2.Label {
        Layout.fillWidth: true
        textFormat: Text.StyledText
        wrapMode: Text.Wrap
        lineHeight: 1.25
        opacity: .9
        Accessible.name: text.replace(/<[^>]+>/g, " ")
    }

    Pill { look: "plain"; symbol: "back"; text: i18nd("orelune", "Back"); onClicked: page.back() }

    RowLayout {
        Layout.fillWidth: true
        spacing: page.unit * 1.2
        AppIcon { icon: page.app.icon; implicitWidth: page.unit * 6 }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: Kirigami.Units.smallSpacing
            QQC2.Label { Layout.fillWidth: true; text: page.app.name; textFormat: Text.PlainText; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight; font.pointSize: Kirigami.Theme.defaultFont.pointSize * 2.1; font.weight: Font.Bold; Accessible.role: Accessible.Heading }
            QQC2.Label { Layout.fillWidth: true; text: page.app.summary; textFormat: Text.PlainText; wrapMode: Text.Wrap; opacity: .8 }
            RowLayout {
                visible: page.app.developer
                spacing: Kirigami.Units.smallSpacing
                QQC2.Label { Layout.maximumWidth: page.unit * 24; text: page.app.developer; textFormat: Text.PlainText; elide: Text.ElideRight; color: Kirigami.Theme.linkColor }
                Symbol { visible: page.app.verified; symbol: "verified"; color: Kirigami.Theme.linkColor; implicitWidth: Math.round(page.unit * .8) }
                QQC2.Label { visible: page.app.verified; text: i18nd("orelune", "Published by its real makers"); font: Kirigami.Theme.smallFont; opacity: .7 }
            }
        }
        ColumnLayout {
            Layout.alignment: Qt.AlignVCenter
            spacing: Kirigami.Units.largeSpacing
            GetButton { Layout.alignment: Qt.AlignRight; app: page.app; large: true }
            Pill { Layout.alignment: Qt.AlignRight; visible: page.app.installed && !page.app.job; look: "plain"; text: i18nd("orelune", "Remove"); onClicked: page.remove() }
        }
    }
    QQC2.Label { Layout.fillWidth: true; visible: text; text: page.app.error; textFormat: Text.PlainText; wrapMode: Text.Wrap; color: Kirigami.Theme.negativeTextColor }

    RowLayout { // the same app from two places
        visible: page.app.offers.length > 1 && !page.app.installed
        spacing: Kirigami.Units.largeSpacing
        QQC2.Label { text: i18nd("orelune", "Get it from"); opacity: .75 }
        Repeater {
            model: page.app.offers
            Chip { required property var modelData; required property int index; text: `${modelData.source}  ${modelData.version}`; on: page.app.chosen === index; onClicked: page.app.chosen = index }
        }
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: facts.implicitHeight + page.unit * 1.4
        radius: 18
        color: Qt.alpha(Kirigami.Theme.textColor, .05)
        RowLayout {
            id: facts
            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: page.unit }
            Fact { Layout.fillWidth: true; Layout.preferredWidth: 1; name: i18nd("orelune", "Ratings: %1", Words.count(page.app.votes)); value: page.app.votes >= 5 ? page.app.stars.toLocaleString(Qt.locale(), "f", 1) : ""; symbol: "star-full" }
            Fact { Layout.fillWidth: true; Layout.preferredWidth: 1; name: i18nd("orelune", "Downloads last month"); value: page.app.installs ? Words.count(page.app.installs) : "" }
            Fact { Layout.fillWidth: true; Layout.preferredWidth: 1; name: page.offer?.download ? i18nd("orelune", "Download") : i18nd("orelune", "On your disk"); value: Words.size(page.offer?.download || page.offer?.size || 0) }
            Fact { Layout.fillWidth: true; Layout.preferredWidth: 1; name: i18nd("orelune", "Suitable for"); value: page.app.age < 0 ? "" : page.app.age < 4 ? i18nd("orelune", "Everyone") : i18nd("orelune", "Age %1+", page.app.age) }
            Fact { Layout.fillWidth: true; Layout.preferredWidth: 1; name: i18nd("orelune", "Its code"); value: page.app.openSource ? i18nd("orelune", "Public") : i18nd("orelune", "Not public") }
            Fact { Layout.fillWidth: true; Layout.preferredWidth: 1; name: i18nd("orelune", "Version"); value: page.app.installedVersion.length > 1 ? page.app.installedVersion : page.offer?.version ?? "" }
        }
    }

    ListView {
        id: pictures
        visible: count > 0
        Layout.fillWidth: true
        implicitHeight: page.unit * 15
        orientation: ListView.Horizontal
        spacing: Kirigami.Units.largeSpacing * 1.5
        model: page.about.pictures ?? []
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        activeFocusOnTab: true
        Keys.onReturnPressed: viewer.show(currentIndex)
        QQC2.ScrollBar.horizontal: Bar {}
        delegate: Rectangle {
            id: frame
            required property var modelData
            required property int index
            width: Math.round(height * Math.min(2.2, Math.max(.45, modelData.ratio)))
            height: pictures.height - page.unit * .6
            radius: 12
            color: Qt.alpha(Kirigami.Theme.textColor, .05)
            border { width: pictures.activeFocus && ListView.isCurrentItem ? 2 : 0; color: Kirigami.Theme.highlightColor }
            Image {
                anchors { fill: parent; margins: 1 }
                source: frame.modelData.small
                fillMode: Image.PreserveAspectFit
                asynchronous: true
                Accessible.role: Accessible.Graphic
                Accessible.name: frame.modelData.caption || i18nd("orelune", "Picture %1 of %2", frame.index + 1, pictures.count)
            }
            HoverHandler { cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: viewer.show(frame.index) }
        }
    }

    GridLayout {
        Layout.fillWidth: true
        columns: page.wide ? 2 : 1
        columnSpacing: page.unit * 2.4
        rowSpacing: page.unit * 1.6

        ColumnLayout {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            Layout.horizontalStretchFactor: 5
            Layout.alignment: Qt.AlignTop
            spacing: Kirigami.Units.largeSpacing
            Heading { text: i18nd("orelune", "What it does") }
            Paper { text: page.about.description ?? "" }
            Heading { visible: news.count > 0; Layout.topMargin: Kirigami.Units.largeSpacing; text: i18nd("orelune", "What's new") }
            Repeater {
                id: news
                model: (page.about.news ?? []).filter(one => one.text).slice(0, 2)
                ColumnLayout {
                    required property var modelData
                    Layout.fillWidth: true
                    spacing: 2
                    QQC2.Label { text: i18nd("orelune", "Version %1, %2", modelData.version, Words.day(modelData.date)); font.weight: Font.DemiBold }
                    Paper { text: modelData.text }
                }
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            Layout.horizontalStretchFactor: 3
            Layout.alignment: Qt.AlignTop
            spacing: Kirigami.Units.largeSpacing
            Heading { text: i18nd("orelune", "What it can reach") }
            Repeater {
                model: page.offer ? Words.access(page.offer) : []
                RowLayout {
                    required property var modelData
                    readonly property color ink: [Kirigami.Theme.positiveTextColor, Kirigami.Theme.textColor, Kirigami.Theme.neutralTextColor][modelData.level]
                    Layout.fillWidth: true
                    spacing: Kirigami.Units.largeSpacing
                    Symbol { Layout.alignment: Qt.AlignTop; symbol: modelData.symbol; color: parent.ink; implicitWidth: Math.round(page.unit * 1.1) }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        QQC2.Label { Layout.fillWidth: true; wrapMode: Text.Wrap; text: modelData.text; color: parent.parent.ink }
                        QQC2.Label { Layout.fillWidth: true; visible: text; wrapMode: Text.Wrap; text: modelData.more ?? ""; font: Kirigami.Theme.smallFont; opacity: .75 }
                    }
                }
            }
            Repeater {
                model: [["homepage", i18nd("orelune", "Website")], ["help", i18nd("orelune", "Help")], ["problem", i18nd("orelune", "Report a problem")], ["donate", i18nd("orelune", "Support its makers")], ["source", i18nd("orelune", "Source code")]].filter(one => page.about.links?.[one[0]])
                Pill { required property var modelData; required property int index; Layout.topMargin: index ? 0 : page.unit * .6; look: "plain"; symbol: "link"; trailing: true; text: modelData[1]; onClicked: Qt.openUrlExternally(page.about.links[modelData[0]]) }
            }
        }
    }

    QQC2.Popup { // one picture, as large as it fits
        id: viewer
        property int at: 0
        readonly property var shot: (page.about.pictures ?? [])[at] ?? null
        function show(index) { at = index; open(); }
        function step(by) { at = (at + by + page.about.pictures.length) % page.about.pictures.length; }
        parent: QQC2.Overlay.overlay
        anchors.centerIn: parent
        width: parent.width - page.unit * 4
        height: parent.height - page.unit * 4
        padding: 0
        modal: true
        focus: true
        QQC2.Overlay.modal: Rectangle { color: Qt.rgba(0, 0, 0, .8) }
        background: null
        contentItem: Item {
            focus: true
            Keys.onLeftPressed: viewer.step(-1)
            Keys.onRightPressed: viewer.step(1)
            Image { id: large; anchors.fill: parent; source: viewer.opened ? viewer.shot?.large ?? "" : ""; fillMode: Image.PreserveAspectFit; asynchronous: true }
            QQC2.BusyIndicator { anchors.centerIn: parent; running: large.status === Image.Loading }
            TapHandler { onTapped: point => point.position.x < large.width / 3 ? viewer.step(-1) : point.position.x > large.width * 2 / 3 ? viewer.step(1) : viewer.close() }
        }
    }
}
