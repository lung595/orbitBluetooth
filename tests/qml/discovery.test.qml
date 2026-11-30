import QtQuick
import qs.Services
import "components/scene"
import "mock"
import "mock/Devices.js" as Devices

// Test of how long a scan lasts (3.0): it runs for as long as the view is
// open, with no duration of its own any more (the old scanSeconds setting,
// shortest 5 s, is ignored), and closing the view stops it. Two views share
// the one scan (the desktop widget during its linger and the popout): one
// still open takes over the scan the other stops, and the Scan chip's Stop
// ends it whoever started it, for good. Made-up devices and a stand-in
// adapter. Run with tests/qml/run.sh.
Item {
    id: h
    width: 520
    height: 880

    FakeRoute {
        id: route
    }
    // As DMS: the service's flag is the adapter's
    Binding {
        target: BluetoothService
        property: "discovering"
        value: BluetoothService.adapter.discovering
    }
    OrbitScene {
        id: scene
        width: 520
        height: 440
        active: false
        autoScan: true
        previewDevices: Devices.list(false, 0)
        audioRoute: route
    }
    // The desktop widget: it scans while the pointer is on it, and 20 s after
    OrbitScene {
        id: desk
        y: 440
        width: 520
        height: 440
        active: true
        autoScan: false
        previewDevices: Devices.list(false, 0)
        audioRoute: route
    }

    Tally {
        id: tally
    }

    readonly property var steps: [
        {
            "then": 100,
            "run": () => {
                // A setting left over from 2.x must not cut the scan short
                scene.prefs._data = {
                    "scanSeconds": "5"
                };
                scene.active = true;
            }
        },
        {
            "then": 5600,
            "run": () => {
                tally.check("opening the view starts a scan", BluetoothService.adapter.discovering, true);
            }
        },
        {
            "then": 50,
            "run": () => {
                tally.check("still scanning past the old shortest duration", BluetoothService.adapter.discovering, true);
                scene.active = false;
            }
        },
        {
            "then": 50,
            "run": () => {
                tally.check("closing the view stops it", BluetoothService.adapter.discovering, false);
                desk.autoScan = true;
                scene.active = true;
            }
        },
        {
            "then": 50,
            "run": () => {
                tally.check("the desktop widget's scan runs on with the popout open", BluetoothService.adapter.discovering, true);
                desk.autoScan = false;
            }
        },
        {
            "then": 50,
            "run": () => {
                tally.check("its linger ends: the open popout takes the scan over", BluetoothService.adapter.discovering, true);
                desk.autoScan = true;
                scene.active = false;
            }
        },
        {
            "then": 50,
            "run": () => {
                tally.check("the popout closes: the lingering widget takes it back", BluetoothService.adapter.discovering, true);
                scene.active = true;
            }
        },
        {
            "then": 50,
            "run": () => {
                scene.stopScan();
            }
        },
        {
            "then": 100,
            "run": () => {
                tally.check("the chip's Stop ends a scan another view started", BluetoothService.adapter.discovering, false);
                tally.check("and no other view starts it again", desk.discovering, false);
                scene.startScan();
            }
        },
        {
            "then": 0,
            "run": () => {
                tally.check("the chip starts it again", BluetoothService.adapter.discovering, true);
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
