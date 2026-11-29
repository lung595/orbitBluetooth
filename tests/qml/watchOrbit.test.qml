import QtQuick
import qs.Common
import qs.Services
import "components/scene"

// Test of the desktop widget's watch face (WatchOrbit): only the connected
// devices that are not hidden, each with its battery ring, and nothing runs
// at rest (the mini-orbit's Timer stops two seconds after a change; with
// Reduce motion a change is instant). Run with tests/qml/run.sh.
Item {
    id: h
    width: 200
    height: 200

    Device {
        id: cans
        address: "AA:00:00:00:00:01"
        name: "Cans"
        icon: "audio-headphones"
        connected: true
        battery: 0.72
    }
    Device {
        id: mouse
        address: "AA:00:00:00:00:02"
        name: "Mouse"
        icon: "input-mouse"
        connected: true
        battery: 0.1
    }
    Device {
        id: keys
        address: "AA:00:00:00:00:03"
        name: "Keys"
        icon: "input-keyboard"
    }
    Device {
        id: buds
        address: "AA:00:00:00:00:04"
        name: "Buds"
        icon: "audio-headset"
        connected: true
    }

    WatchOrbit {
        id: face
        anchors.fill: parent
        previewDevices: [cans, mouse, keys, buds]
    }

    Tally {
        id: tally
    }
    function all(root, pred, found) {
        const out = found || [];
        for (let i = 0; i < root.children.length; i++) {
            if (pred(root.children[i]))
                out.push(root.children[i]);
            all(root.children[i], pred, out);
        }
        return out;
    }
    function mini() {
        return all(face, c => c.moving !== undefined && c.replan !== undefined)[0];
    }
    function planets() {
        return all(face, c => c.spot !== undefined && c.level !== undefined);
    }
    function shown() {
        return mini().shown.map(d => d.name);
    }

    // Each step returns how long to wait before the next one
    readonly property var steps: [
        () => {
            tally.check("connected devices only", shown(), ["Cans", "Mouse", "Buds"]);
            SettingsData.pluginSettings = Object.assign({}, SettingsData.pluginSettings, {
                "hiddenDevices": {
                    "AA:00:00:00:00:04": "Buds"
                }
            });
            PluginService.pluginDataChanged("orbitBluetooth");
            return 150;
        },
        () => {
            tally.check("a hidden device leaves the face", shown(), ["Cans", "Mouse"]);
            tally.check("a change moves the glyphs", mini().moving, true);
            return 2400;
        },
        () => {
            tally.check("at rest nothing runs", mini().moving, false);
            tally.check("one glyph per device once the move is over", planets().length, 2);
            tally.check("each ringed by its battery", planets().map(p => p.level).sort(), [10, 72]);
            SettingsData.reduceMotion = true;
            keys.connected = true;
            return 150;
        },
        () => {
            tally.check("Reduce motion: a new device is placed at once", [shown(), mini().moving, planets().length], [["Cans", "Mouse", "Keys"], false, 3]);
            BluetoothService.enabled = false;
            return 150;
        },
        () => {
            tally.check("Bluetooth off: an empty face", [shown(), planets().length], [[], 0]);
            BluetoothService.enabled = true;
            SettingsData.reduceMotion = false;
            return 150;
        }
    ]
    property int at: 0
    Timer {
        id: clock
        onTriggered: h.next()
    }
    function next() {
        if (at >= steps.length) {
            tally.finish();
            return;
        }
        clock.interval = steps[at++]();
        clock.start();
    }
    Component.onCompleted: {
        clock.interval = 150;
        clock.start();
    }
}
