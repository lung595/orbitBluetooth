import QtQuick
import QtQuick.Controls.Material
import qs.Common
import qs.Services
import "../../components/device"

// The bar pill (PillOrbit) of the live preview's devices, on a strip like
// DMS's bar (default sizes: 20 px icon, 30 px pill), as it is and zoomed three
// times on its pixels, with its own events. Loaded by
// live.qml's panel, whose `win` and `scene` it reads. In check mode, a `pill`
// argument scrolls the panel down to it so the capture shows it.
Item {
    id: pane
    width: parent ? parent.width : 300
    implicitHeight: col.implicitHeight

    // The bar widget's own rules: connected, not hidden, and the icon's colour
    // BlueZ drops every connection when the adapter goes off; the mock service does not
    readonly property var connected: BluetoothService.enabled ? win.devices.filter(d => d.connected && !scene.prefs.isHidden(d.address)) : []
    readonly property color iconColor: BluetoothService.enabled ? (connected.length ? Theme.primary : Theme.widgetIconColor ?? Theme.surfaceText) : Theme.surfaceVariantText

    // live.qml's event button: its inline component is not seen from here
    component EventButton: Button {
        width: parent ? parent.cell : 0
        implicitHeight: 36
        topInset: 0
        bottomInset: 0
        leftPadding: 6
        rightPadding: 6
        font.pixelSize: 11
    }

    Binding {
        target: panel
        property: "contentY"
        value: Math.max(0, panel.contentHeight - panel.height)
        when: win.shot && win.args.indexOf("pill") >= 0
    }

    Column {
        id: col
        width: parent.width
        spacing: 6

        Label {
            text: "Pastille de la barre"
            font.bold: true
            topPadding: 10
        }

        Rectangle {
            id: bar
            width: Math.max(96, pill.width + 32)
            height: 40
            color: Theme.surfaceContainer

            Rectangle {
                anchors.centerIn: parent
                width: pill.width + 16
                height: 30
                radius: height / 2
                color: Theme.surfaceContainerHigh
            }
            PillOrbit {
                id: pill
                anchors.centerIn: parent
                devices: pane.connected
                power: PluginService.globalVars.orbitBluetooth?.power ?? ({})
                bluetoothOn: BluetoothService.enabled
                iconColor: pane.iconColor
                iconSize: 20
            }
        }

        // The same pixels, three times bigger: what a 10 px glyph really shows
        ShaderEffectSource {
            width: bar.width * 3
            height: bar.height * 3
            sourceItem: bar
            smooth: false
        }

        Grid {
            columns: 2
            spacing: 6
            readonly property real cell: (col.width - spacing) / 2

            EventButton {
                text: "Connecter"
                onClicked: {
                    const b = win.connectable.map(win.bodyOf).find(b => b && !b.connected && b.phase === "idle");
                    if (b)
                        scene.startConnect(b);
                }
            }
            EventButton {
                text: "Déconnecter"
                onClicked: {
                    const b = win.connectable.map(win.bodyOf).find(b => b && b.connected && b.phase === "idle");
                    if (b)
                        scene.startDisconnect(b);
                }
            }
            EventButton {
                text: BluetoothService.enabled ? "Couper le Bluetooth" : "Allumer le Bluetooth"
                onClicked: BluetoothService.setBluetoothEnabled(!BluetoothService.enabled)
            }
            EventButton {
                readonly property bool low: (win.changes[win.pad]?.battery ?? 1) < 0.15
                text: low ? "Batterie normale" : "Batterie critique"
                onClicked: win.change(win.pad, {
                        "battery": low ? 0.72 : 0.09
                    })
            }
        }
    }
}
