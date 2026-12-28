// Light or dark, accent colour and wallpaper
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3
import org.kde.plasma.plasmoid

Page {
    id: page

    required property var centre
    property string wallpaper: Plasmoid.currentWallpaper()
    signal settings(string module)

    title: centre.tr("Appearance", "kcm_screenlocker")
    rows: 26

    // A ring around whatever is chosen or reached with the keyboard
    component Ring: Rectangle {
        property bool chosen
        property bool focused
        anchors.fill: parent
        color: "transparent"
        border.width: chosen || focused ? 2 : 1
        border.color: chosen ? Kirigami.Theme.highlightColor : focused ? Kirigami.Theme.textColor : Qt.alpha(Kirigami.Theme.textColor, .15)
    }
    component Heading: PC3.Label {
        Layout.fillWidth: true
        font.weight: Font.DemiBold
        elide: Text.ElideRight
    }

    RowLayout {
        spacing: Kirigami.Units.largeSpacing
        Repeater {
            model: [
                { id: "light", name: page.centre.tr("Light", "kcm_lookandfeel", "@option:radio Light global theme"), halves: ["day", "day"] },
                { id: "auto", name: page.centre.tr("Automatic", "kcm_kscreen"), halves: ["day", "night"] },
                { id: "dark", name: page.centre.tr("Dark", "kcm_lookandfeel", "@option:radio Dark global theme"), halves: ["night", "night"] }]
            delegate: PC3.AbstractButton {
                id: card
                required property var modelData
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                checked: Plasmoid.mode === modelData.id
                Accessible.role: Accessible.RadioButton
                Accessible.name: modelData.name
                onClicked: Plasmoid.mode = modelData.id
                Keys.onReturnPressed: clicked()
                contentItem: ColumnLayout {
                    spacing: Kirigami.Units.smallSpacing
                    // A small desktop: a bar, a window and the dock, by day, by night or half and half
                    Item {
                        Layout.fillWidth: true
                        Layout.preferredHeight: width * .62
                        Repeater {
                            model: card.modelData.halves
                            delegate: Item {
                                id: half
                                required property string modelData
                                required property int index
                                readonly property bool night: modelData === "night"
                                x: index * parent.width / 2
                                width: parent.width / 2
                                height: parent.height
                                clip: true
                                Item {
                                    x: -half.x
                                    width: half.parent.width
                                    height: parent.height
                                    Rectangle { anchors.fill: parent; radius: 10; gradient: Gradient { GradientStop { position: 0; color: half.night ? "#232a52" : "#a9c6f5" } GradientStop { position: 1; color: half.night ? "#4a3f78" : "#e6dcf6" } } }
                                    Rectangle { x: parent.width * .18; y: parent.height * .2; width: parent.width * .64; height: parent.height * .5; radius: 5; color: half.night ? "#25262c" : "#ffffff"
                                        Rectangle { x: 5; y: 5; width: 5; height: 5; radius: 3; color: "#f0606c" }
                                        Rectangle { x: 5; y: parent.height - 10; width: parent.width * .4; height: 5; radius: 3; color: Kirigami.Theme.highlightColor } }
                                    Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: parent.height * .82; width: parent.width * .44; height: parent.height * .11; radius: height / 2; color: half.night ? "#a0202228" : "#c0ffffff" }
                                }
                            }
                        }
                        Ring { radius: 10; chosen: card.checked; focused: card.visualFocus }
                    }
                    PC3.Label { Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; text: card.modelData.name; elide: Text.ElideRight; font.weight: card.checked ? Font.DemiBold : Font.Normal }
                }
            }
        }
    }

    Heading { text: page.centre.tr("Accent color", "kcm_colors") }
    Flow {
        id: dots
        Layout.fillWidth: true
        spacing: Kirigami.Units.smallSpacing

        component Dot: PC3.AbstractButton {
            id: dot
            property alias fill: circle.color
            property string symbol
            implicitWidth: Math.round(Kirigami.Units.gridUnit * 1.6)
            implicitHeight: implicitWidth
            Accessible.role: Accessible.RadioButton
            Keys.onReturnPressed: clicked()
            PC3.ToolTip.text: Accessible.name
            PC3.ToolTip.visible: hovered
            PC3.ToolTip.delay: Kirigami.Units.toolTipDelay
            contentItem: Item {
                Rectangle {
                    id: circle
                    anchors { fill: parent; margins: 4 }
                    radius: width / 2
                    Kirigami.Icon { anchors.centerIn: parent; width: 14; height: 14; visible: dot.symbol; source: dot.symbol ? `orelune-${dot.symbol}-symbolic` : "" }
                }
                Ring { radius: width / 2; visible: dot.checked || dot.visualFocus; border { width: 2; color: Kirigami.Theme.textColor } }
            }
        }

        // The first one stands for the theme's own colour
        readonly property var colours: [
            { name: "Orelune", value: "" }, { name: "Violet", value: "#8a5cf0" }, { name: "Rose", value: "#e0457b" }, { name: "Ember", value: "#e8622c" },
            { name: "Moon", value: "#d6a84e" }, { name: "Leaf", value: "#3f9c4a" }, { name: "Lagoon", value: "#138f8a" }, { name: "Stone", value: "#6b7280" }]
        readonly property string accent: Plasmoid.accent.valid ? Plasmoid.accent.toString() : ""
        readonly property bool own: !Plasmoid.accentFromWallpaper && !colours.some(one => one.value === accent)

        Repeater {
            model: dots.colours
            delegate: Dot {
                required property var modelData
                fill: modelData.value || "#2e6be6"
                checked: !Plasmoid.accentFromWallpaper && modelData.value === dots.accent
                Accessible.name: modelData.name
                onClicked: Plasmoid.accent = modelData.value || undefined
            }
        }
        Dot {
            fill: Qt.alpha(Kirigami.Theme.textColor, .12)
            symbol: "picture"
            checked: Plasmoid.accentFromWallpaper
            Accessible.name: page.centre.tr("Accent color from wallpaper", "kcm_colors", "@item:inlistbox Accent color from wallpaper")
            onClicked: Plasmoid.accentFromWallpaper = true
        }
        Dot {
            fill: dots.own ? Plasmoid.accent : Qt.alpha(Kirigami.Theme.textColor, .12)
            symbol: "dropper"
            checked: dots.own
            Accessible.name: page.centre.tr("Custom accent color", "kcm_colors", "@item:inlistbox User-chosen custom accent color")
            onClicked: page.centre.pickColour()
        }
    }

    Heading { text: page.centre.tr("Wallpaper", "libplasma6") }
    GridLayout {
        columns: 3
        uniformCellWidths: true
        columnSpacing: Kirigami.Units.largeSpacing
        rowSpacing: Kirigami.Units.largeSpacing

        Repeater {
            model: Plasmoid.wallpapers
            delegate: PC3.AbstractButton {
                id: picture
                required property string modelData
                Layout.fillWidth: true
                Layout.preferredHeight: width * .62
                checked: page.wallpaper === modelData
                Accessible.role: Accessible.RadioButton
                Accessible.name: modelData.split("/").pop()
                onClicked: { Plasmoid.setWallpaper(modelData); page.wallpaper = modelData; }
                Keys.onReturnPressed: clicked()
                contentItem: Item {
                    Kirigami.ShadowedImage {
                        anchors.fill: parent
                        radius: 10
                        fillMode: Image.PreserveAspectCrop
                        source: "file://" + picture.modelData + "/contents/" + (Plasmoid.dark ? "screenshot_dark.jpg" : "screenshot.jpg")
                    }
                    Ring { radius: 10; chosen: picture.checked; focused: picture.visualFocus }
                }
            }
        }
        PC3.AbstractButton {
            id: other
            Layout.fillWidth: true
            Layout.preferredHeight: width * .62
            Accessible.name: page.centre.tr("Open Image", "gwenview")
            PC3.ToolTip.text: Accessible.name
            PC3.ToolTip.visible: hovered
            PC3.ToolTip.delay: Kirigami.Units.toolTipDelay
            onClicked: page.centre.pickPicture()
            Keys.onReturnPressed: clicked()
            contentItem: Rectangle {
                radius: 10
                color: Qt.alpha(Kirigami.Theme.textColor, .08)
                Kirigami.Icon { anchors.centerIn: parent; width: Kirigami.Units.iconSizes.smallMedium; height: width; source: "orelune-add-symbolic" }
                Ring { radius: 10; focused: other.visualFocus }
            }
        }
    }
    PC3.Switch {
        Layout.fillWidth: true
        text: page.centre.tr("Glass panels")
        checked: Plasmoid.glass
        onToggled: Plasmoid.glass = checked
        Keys.onReturnPressed: { toggle(); toggled(); }
    }
    PC3.Button { Layout.alignment: Qt.AlignRight; flat: true; text: page.centre.tr("System Settings", "systemsettings"); onClicked: page.settings("kcm_lookandfeel") }
}
