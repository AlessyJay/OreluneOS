// The devices this computer knows. New ones are paired in System Settings.
import QtQuick
import QtQuick.Layouts
import org.kde.bluezqt as BluezQt
import org.kde.plasma.components as PC3

Page {
    id: page

    required property var centre
    signal settings(string module)

    title: "Bluetooth"
    extra: PC3.Switch {
        checked: page.centre.bluetoothOn
        Accessible.name: page.title
        onToggled: page.centre.setBluetooth(checked)
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 2
        Repeater {
            model: page.centre.bluetoothOn ? BluezQt.Manager.devices.filter(device => device.paired) : []
            delegate: Entry {
                required property var modelData
                symbol: "bluetooth"
                text: modelData.name
                on: modelData.connected
                status: (on ? page.centre.tr("Connected") : page.centre.tr("Not connected")) + (modelData.battery ? `, ${modelData.battery.percentage}%` : "")
                onClicked: {
                    const call = on ? modelData.disconnectFromDevice() : modelData.connectToDevice();
                    busy = true;
                    call.finished.connect(() => busy = false);
                }
            }
        }
    }
    PC3.Button { Layout.alignment: Qt.AlignRight; flat: true; text: page.centre.tr("Add a device"); onClicked: page.settings("kcm_bluetooth") }
}
