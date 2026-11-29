import QtQuick
import qs.Services
import "components/scene"
import "mock"
import "mock/Devices.js" as Devices

// Test of how long a scan lasts (3.0): it runs for as long as the view is
// open, with no duration of its own any more (the old scanSeconds setting,
// shortest 5 s, is ignored), and closing the view stops it. Made-up devices
// and a stand-in adapter. Run with tests/qml/run.sh.
Item {
    id: h
    width: 520
    height: 440

    FakeRoute {
        id: route
    }
    OrbitScene {
        id: scene
        anchors.fill: parent
        active: false
        autoScan: true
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
            "then": 0,
            "run": () => {
                tally.check("closing the view stops it", BluetoothService.adapter.discovering, false);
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
