import QtQuick
import qs.Common
import qs.Services
import qs.Widgets
import qs.Modules.Plugins
import "components/device"
import "components/scene"
import "components/common/Hidden.js" as Hidden
import "components/device/Battery.js" as Battery
import "components/device/TileText.js" as TileText
import "diagnostics/Log.js" as Log

// Bar pill + bar popout + Control Center tile. The Control Center detail is a
// fresh instance created when the tile expands and destroyed when it
// collapses, so scanning and animation live exactly as long as the panel.
PluginComponent {
    id: root

    // One memory write each way: which surfaces are alive shows in a report
    Component.onCompleted: Log.event("ORB-I020", {
        "surface": "widget"
    })
    Component.onDestruction: Log.event("ORB-I021", {
        "surface": "widget"
    })

    // The sky color shared with the scene
    readonly property NightColors night: NightColors {}

    // Devices hidden in the black hole are left out here too
    readonly property var hiddenDevices: pluginData.hiddenDevices ?? ({})
    readonly property var connectedDevices: {
        const all = BluetoothService.adapter?.devices?.values ?? [];
        return all.filter(d => d && d.connected && !Hidden.isHidden(hiddenDevices, d.address));
    }
    readonly property var overrides: pluginData.glyphOverrides ?? ({})
    // What the daemon publishes: UPower's battery readings, the headsets' noise control
    readonly property var globals: PluginService.globalVars[pluginId] ?? ({})
    // The bar icon's colour, one rule for the horizontal and vertical pills
    readonly property color iconColor: BluetoothService.enabled ? (connectedDevices.length ? Theme.primary : Theme.widgetIconColor ?? Theme.surfaceText) : Theme.surfaceVariantText

    // --- Control Center -------------------------------------------------------
    // Off keeps the plain rune, as DMS's own Bluetooth tile does: the struck-out
    // one read as broken, and the tile's unfilled look already says off
    ccWidgetIcon: !BluetoothService.enabled ? "bluetooth" : TileText.icon(connectedDevices, overrides)
    ccWidgetPrimaryText: "OrbitBluetooth"
    ccWidgetSecondaryText: TileText.subtitle(BluetoothService.available, BluetoothService.enabled, connectedDevices, overrides, globals, pluginData.ancEnabled ?? true)
    ccWidgetIsActive: BluetoothService.enabled
    // Compact orbit (440 / 1.4) when the Control Center opens; grows while a
    // detail card is open so the card fits without scrolling
    property real ccCardFit: 0
    ccDetailHeight: Math.max(314, Math.ceil(ccCardFit))

    onCcWidgetToggled: BluetoothService.toggleBluetooth()

    ccDetailContent: Component {
        Rectangle {
            radius: Theme.cornerRadius
            color: root.night.sky
            clip: true

            OrbitScene {
                anchors.fill: parent
                active: true
                cornerRadius: Theme.cornerRadius
                foldVolume: true
                onFocusFitHeightChanged: root.ccCardFit = focusFitHeight
                Component.onDestruction: root.ccCardFit = 0
            }
        }
    }

    // --- Bar ------------------------------------------------------------------
    // A middle click on the pill steps the first headset to its next noise
    // control mode (the daemon's session, as DMS's media pill pauses on one).
    // Nothing happens without a headset Orbit can talk to.
    function cycleAnc() {
        const anc = PluginService.pluginDaemonInstances[pluginId]?.anc;
        const address = anc?.primary("") ?? "";
        if (address)
            anc.cycle(address);
    }

    horizontalBarPill: Component {
        PillOrbit {
            devices: root.connectedDevices
            overrides: root.overrides
            power: root.globals.power ?? ({})
            bluetoothOn: BluetoothService.enabled
            iconColor: root.iconColor
            iconSize: root.iconSize

            // The pill's own area takes the left and right buttons only
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.MiddleButton
                onClicked: root.cycleAnc()
            }
        }
    }

    verticalBarPill: Component {
        Item {
            id: vertical
            implicitWidth: column.implicitWidth
            implicitHeight: column.implicitHeight
            // The lowest battery of the connected devices, -1 when none tells
            readonly property int percent: TileText.lowest(root.connectedDevices, root.globals.power)

            Column {
                id: column
                spacing: 2
                DankIcon {
                    name: BluetoothService.enabled && root.connectedDevices.length > 0 ? "bluetooth_connected" : "bluetooth"
                    size: root.iconSize
                    color: root.iconColor
                    anchors.horizontalCenter: parent.horizontalCenter
                }
                StyledText {
                    visible: root.connectedDevices.length > 0
                    text: root.connectedDevices.length
                    color: Theme.primary
                    font.pixelSize: Theme.fontSizeSmall
                    anchors.horizontalCenter: parent.horizontalCenter
                }
                StyledText {
                    visible: vertical.percent >= 0
                    text: vertical.percent + "%"
                    color: vertical.percent <= Battery.CRITICAL_MAX ? Theme.error : Theme.primary
                    font.pixelSize: Theme.fontSizeSmall
                    anchors.horizontalCenter: parent.horizontalCenter
                }
            }
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.MiddleButton
                onClicked: root.cycleAnc()
            }
        }
    }

    pillRightClickAction: () => BluetoothService.toggleBluetooth()

    popoutWidth: 520
    // Grows while a detail card is open, like the Control Center tile
    property real popCardFit: 0
    popoutHeight: Math.max(440, Math.ceil(popCardFit))

    popoutContent: Component {
        Item {
            id: pop
            property var parentPopout: null
            width: parent ? parent.width : 0
            implicitHeight: root.popoutHeight

            Rectangle {
                anchors.fill: parent
                radius: Theme.cornerRadius
                color: root.night.sky
                clip: true

                OrbitScene {
                    anchors.fill: parent
                    cornerRadius: Theme.cornerRadius
                    foldVolume: true
                    // The popout keeps its content loaded; only run while shown
                    active: pop.parentPopout ? pop.parentPopout.shouldBeVisible : true
                    onFocusFitHeightChanged: root.popCardFit = focusFitHeight
                    Component.onDestruction: root.popCardFit = 0
                }
            }
        }
    }
}
