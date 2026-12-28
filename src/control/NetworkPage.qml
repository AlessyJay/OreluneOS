// The networks around, with a password field where one is needed
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.networkmanagement as NM

Page {
    id: page

    required property var centre
    property string asking // the network whose password is asked for
    property string trouble
    signal settings(string module)

    title: centre.hasWifi ? "Wi-Fi" : centre.tr("Network")
    extra: PC3.Switch {
        visible: page.centre.hasWifi
        checked: page.centre.radios.wirelessEnabled
        Accessible.name: page.title
        onToggled: page.centre.networkHandler.enableWireless(checked)
    }

    Connections {
        target: page.centre.networkHandler
        function onConnectionActivationFailed(connection, message) { page.trouble = message; }
    }
    Timer { interval: 10000; repeat: true; triggeredOnStart: true; running: page.centre.expanded && page.centre.hasWifi; onTriggered: page.centre.networkHandler.requestScan() }

    PC3.Label { Layout.fillWidth: true; visible: text; text: page.trouble; textFormat: Text.PlainText; wrapMode: Text.Wrap; color: Kirigami.Theme.negativeTextColor }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 2
        Repeater {
            model: NM.AppletProxyModel { sourceModel: NM.NetworkModel {} }
            delegate: ColumnLayout {
                id: entry
                required property var model
                readonly property bool active: model.ConnectionState === NM.Enums.Activated
                readonly property bool busy: model.ConnectionState === NM.Enums.Activating
                readonly property bool secret: !model.Uuid && model.Type === NM.Enums.Wireless
                    && [NM.Enums.StaticWep, NM.Enums.WpaPsk, NM.Enums.Wpa2Psk, NM.Enums.SAE].includes(model.SecurityType)
                readonly property bool asked: page.asking === model.ItemUniqueName

                function connect(password) {
                    const handler = page.centre.networkHandler;
                    page.trouble = "";
                    if (active || busy) handler.deactivateConnection(model.ConnectionPath, model.DevicePath);
                    else if (model.Uuid) handler.activateConnection(model.ConnectionPath, model.DevicePath, model.SpecificPath);
                    else if (!secret) handler.addAndActivateConnection(model.DevicePath, model.SpecificPath);
                    else if (password) { handler.addAndActivateConnection(model.DevicePath, model.SpecificPath, password); page.asking = ""; }
                    else { page.asking = asked ? "" : model.ItemUniqueName; if (asked) field.forceActiveFocus(); }
                }

                Layout.fillWidth: true
                spacing: 0

                Entry {
                    symbol: entry.model.Type !== NM.Enums.Wireless ? "wired" : "wifi-" + Math.min(3, Math.round(entry.model.Signal / 30))
                    text: entry.model.ItemUniqueName
                    status: entry.active ? page.centre.tr("Connected") : entry.busy ? page.centre.tr("Connecting…") : ""
                    on: entry.active
                    busy: entry.busy
                    locked: entry.model.Type === NM.Enums.Wireless && entry.model.SecurityType > NM.Enums.NoneSecurity && entry.model.SecurityType !== NM.Enums.OWE
                    onClicked: entry.connect("")
                }
                RowLayout {
                    Layout.margins: Kirigami.Units.smallSpacing
                    visible: entry.asked
                    PlasmaExtras.PasswordField {
                        id: field
                        Layout.fillWidth: true
                        placeholderText: page.centre.tr("Password")
                        onAccepted: if (join.enabled) join.clicked()
                    }
                    PC3.Button {
                        id: join
                        text: page.centre.tr("Connect")
                        enabled: field.text.length >= 5 // the shortest there is, for old WEP networks
                        onClicked: { const password = field.text; field.clear(); entry.connect(password); }
                    }
                }
            }
        }
    }
    PC3.Button { Layout.alignment: Qt.AlignRight; flat: true; text: page.centre.tr("Network settings"); onClicked: page.settings("kcm_networkmanagement") }
}
