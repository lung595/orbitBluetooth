import QtQuick
import qs.Common
import qs.Widgets
import "DeviceCatalog.js" as Catalog
import "Battery.js" as Battery
import "MiniOrbit.js" as MiniOrbit

// The horizontal bar pill's picture: the Bluetooth icon with the connected
// devices' bare glyphs on a still mini-orbit around it (MiniOrbit.js). Nothing
// runs at rest: a change moves the glyphs with a 33 ms Timer for two seconds,
// then it stops. Not a QML animation: a running one redraws every shell window
// at the screen's rate. With Reduce motion a change is instant.
Item {
    id: orbit

    property var devices: []        // connected and not hidden, in the bar's order
    property var overrides: ({})
    property bool bluetoothOn: true
    property color iconColor: Theme.primary
    property real iconSize: 20

    implicitWidth: Math.round(iconSize * 2.4)
    implicitHeight: iconSize

    function critical(d) {
        return !!d?.batteryAvailable && Math.round(d.battery * 100) <= Battery.CRITICAL_MAX;
    }

    Item {
        id: mini
        anchors.fill: parent

        readonly property var shown: orbit.bluetoothOn ? orbit.devices.slice(0, MiniOrbit.MAX) : []
        // A string, so a fresh list of the same devices is no change
        readonly property string keys: shown.map(d => d.address).join("\n")
        // The moves under way (MiniOrbit.plan) and how far along they are, eased
        property var glyphs: []
        property real e: 1
        property real phase: -MiniOrbit.TURN
        property double started: 0

        onKeysChanged: replan(true)
        Connections {
            target: orbit
            // Bluetooth may go off after its devices have dropped: those still leaving sink instead
            function onBluetoothOnChanged() {
                mini.replan(true);
            }
        }
        // Where the glyphs are when the pill appears: no move
        Component.onCompleted: replan(false)

        function replan(move) {
            const kinds = {};
            for (const p of glyphs)
                kinds[p.key] = p.kind;
            for (const d of shown)
                kinds[d.address] = Catalog.resolve(d, orbit.overrides);
            const plan = MiniOrbit.plan(glyphs, e, keys ? keys.split("\n") : [], phase, orbit.bluetoothOn);
            phase = plan.phase;
            if (move && !SettingsData.reduceMotion) {
                started = Date.now();
                e = 0;
                glyphs = plan.glyphs.map(p => Object.assign(p, {
                        "kind": kinds[p.key]
                    }));
                tick.start();
            } else {
                tick.stop();
                e = 1;
                glyphs = plan.glyphs.filter(p => !p.gone).map(p => Object.assign(p, {
                        "kind": kinds[p.key]
                    }));
            }
        }

        Timer {
            id: tick
            interval: 33
            repeat: true
            onTriggered: {
                const t = (Date.now() - mini.started) / MiniOrbit.SPAN;
                if (t < 1) {
                    mini.e = MiniOrbit.ease(t);
                    return;
                }
                stop();
                mini.e = 1;
                if (mini.glyphs.some(p => p.gone))
                    mini.glyphs = mini.glyphs.filter(p => !p.gone);
            }
        }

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
}
