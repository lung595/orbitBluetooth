import QtQuick
import qs.Common
import qs.Services
import "components/scene"
import "mock"
import "mock/Devices.js" as Devices

// Test of how often the new-device offer writes its memory (3.0): a write
// rewrites DMS's settings file and reloads every surface, so a device list
// that brings nothing new to remember must not write. Nine headphones seen
// the same day share one "last seen" day: enough for QML's unstable sort to
// shuffle them, which once read as a change on every list. Made-up devices;
// settings writes reload the preferences at once, as DMS does. Run with
// tests/qml/run.sh.
Item {
    id: h
    width: 520
    height: 440

    FakeRoute {
        id: route
    }
    function strangers(n) {
        const out = [];
        for (let i = 0; i < n; i++)
            out.push(Devices.make("02:00:00:00:40:" + (10 + i), "Buds " + i, "audio-headset", false, false, 0));
        return out;
    }
    OrbitScene {
        id: scene
        anchors.fill: parent
        active: true
        autoScan: false
        previewDevices: h.strangers(9)
        audioRoute: route
    }
    Tally {
        id: tally
    }
    property int writes: 0
    Connections {
        target: PluginService
        function onSavedChanged() {
            h.writes++;
            SettingsData.pluginSettings = Object.assign({}, SettingsData.pluginSettings, PluginService.saved);
            PluginService.pluginDataChanged("orbitBluetooth");
        }
    }
    function add(device) {
        scene.previewDevices = scene.previewDevices.concat([device]);
        scene.refresh();
    }

    readonly property var steps: [
        {
            "then": 50,
            "run": () => {
                // All nine and the mice in the list the offer is given
                SettingsData.pluginSettings = Object.assign({}, SettingsData.pluginSettings, {
                    "maxDevices": "16"
                });
                PluginService.pluginDataChanged("orbitBluetooth");
                scene.refresh();
            }
        },
        {
            "then": 3300,
            "run": () => {
                BluetoothService.discovering = true;
            }
        },
        {
            "then": 150,
            "run": () => {
                tally.check("a scan remembers the headphones around: one write", h.writes, 1);
                h.add(Devices.make("02:00:00:00:50:01", "Desk Mouse", "input-mouse", false, false, 0));
            }
        },
        {
            "then": 150,
            "run": () => {
                h.add(Devices.make("02:00:00:00:50:02", "Desk Mouse 2", "input-mouse", false, false, 0));
            }
        },
        {
            "then": 150,
            "run": () => {
                tally.check("mice joining (nothing to remember): no more writes", h.writes, 1);
            }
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
        const step = steps[at++];
        step.run();
        clock.interval = Math.max(1, step.then);
        clock.start();
    }
    Component.onCompleted: Qt.callLater(next)
}
