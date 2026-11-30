import QtQuick
import qs.Common
import qs.Widgets
import "DeviceCatalog.js" as Catalog
import "Battery.js" as Battery
import "MiniOrbit.js" as MiniOrbit
import "TileText.js" as TileText

// The horizontal bar pill's picture: the Bluetooth icon with the connected
// devices' bare glyphs on a still mini-orbit around it (MiniOrbit.js), and
// the lowest of their batteries beside it. Nothing runs at rest
// (MiniOrbitMotion moves the glyphs for two seconds after a change).
Item {
    id: orbit

    property var devices: []        // connected and not hidden, in the bar's order
    property var overrides: ({})
    property var power: ({})        // UPower's readings the daemon publishes, by address
    property bool bluetoothOn: true
    property color iconColor: Theme.primary
    property real iconSize: 20

    // The lowest battery of the glyphs shown, -1 when none tells
    readonly property int percent: TileText.lowest(mini.shown, power)

    implicitWidth: mini.width + (percent >= 0 ? Theme.spacingXS + percentLabel.implicitWidth : 0)
    implicitHeight: iconSize

    function critical(d) {
        return !!d?.batteryAvailable && Math.round(d.battery * 100) <= Battery.CRITICAL_MAX;
    }

    MiniOrbitMotion {
        id: mini
        width: Math.round(orbit.iconSize * 2.4)
        height: parent.height
        devices: orbit.devices
        overrides: orbit.overrides
        bluetoothOn: orbit.bluetoothOn

        // The plain rune: the glyphs already say what is connected, and the
        // connected icon's two dots would sit under the glyphs beside it. Off
        // too, like the Control Center tile: its grey (iconColor) says off
        DankIcon {
            anchors.centerIn: parent
            name: "bluetooth"
            size: orbit.iconSize
            color: orbit.iconColor
        }

        Repeater {
            model: mini.glyphs
            DeviceGlyph {
                required property var modelData
                readonly property var device: mini.shown.find(d => d.address === modelData.key) ?? null
                readonly property var move: MiniOrbit.at(modelData, mini.e)
                readonly property var spot: MiniOrbit.place(mini.width / 2, mini.height / 2, orbit.iconSize, move.a, move.r)
                x: spot.x - width / 2
                y: spot.y - height / 2
                width: spot.size
                height: width
                // In front of the icon on the near half, behind it on the far half and while sinking into it
                z: spot.depth - (move.r < 0.99 ? 2 : 0)
                opacity: move.o * spot.haze
                kind: device ? Catalog.resolve(device, orbit.overrides) : modelData.kind
                color: device && orbit.critical(device) ? Theme.error : Theme.primary
                // About a 1.1 px line at any size: the path is drawn in 24 units and scaled
                stroke: 26 / Math.max(1, width)
            }
        }
    }

    StyledText {
        id: percentLabel
        visible: orbit.percent >= 0
        anchors.left: mini.right
        anchors.leftMargin: Theme.spacingXS
        anchors.verticalCenter: parent.verticalCenter
        text: orbit.percent + "%"
        font.pixelSize: Theme.fontSizeSmall
        color: orbit.percent <= Battery.CRITICAL_MAX ? Theme.error : orbit.iconColor
    }
}
