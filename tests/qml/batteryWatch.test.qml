import QtQuick
import Quickshell.Bluetooth
import "components/battery"
import "components/common"

// Test of the battery history wiring: DeviceLog's readings reach
// BatteryWatch, a disconnect or a charge stores the discharge, what the
// views show is published (devices not connected included), a device with
// no level stores nothing, and the low-battery warning comes once per
// discharge, held back by Do not disturb. A stand-in replaces the history
// file. One step every 50 ms. Run with tests/qml/run.sh.
Item {
    id: h

    // The history file, in memory: what was stored, and what it gives back
    QtObject {
        id: store
        property var recorded: []
        property var stored: ({
                "AA:00:00:00:00:03": [
                    {
                        "start": 0,
                        "end": 3600000,
                        "from": 90,
                        "to": 80
                    }
                ]
            })
        property int reads: 0
        function recordSession(address, session) {
            recorded = recorded.concat([[address, session]]);
            stored[address] = (stored[address] || []).concat([session]);
        }
        function sessionsOf(address) {
            reads++;
            return stored[address] || [];
        }
    }

    property var published: ({})
    property var warned: []

    DeviceLog {
        id: log
        publish: (name, value) => h.published[name] = value
        onLinked: (device, connected, initial) => watch.linked(device, connected)
        onReading: (device, percent, charging) => watch.reading(device, percent, charging)
    }
    BatteryWatch {
        id: watch
        store: store
        threshold: 15
        publish: (name, value) => h.published[name] = value
        onLow: (device, percent) => h.warned = h.warned.concat([[device.address, percent]])
    }

    Device {
        id: xm6
        address: "AA:00:00:00:00:01"
        name: "WH-1000XM6"
        connected: true
        battery: 0.5
    }
    // Earbuds whose level only the noise-control helper knows: no Battery1
    Device {
        id: buds
        address: "AA:00:00:00:00:02"
        name: "WF-1000XM5"
        connected: true
        batteryAvailable: false
    }
    // Paired, not connected, with sessions from an earlier day
    Device {
        id: away
        address: "AA:00:00:00:00:03"
        name: "Desk speaker"
    }

    Tally {
        id: tally
    }

    property var steps: [() => {
            Bluetooth.list = Bluetooth.devices = [xm6, buds, away];
        }, () => {
            tally.check("a device not connected is published from its stored sessions", [h.published.batteryHistory?.[away.address]?.name, h.published.batteryHistory?.[away.address]?.usable], ["Desk speaker", 1]);
            tally.check("devices with no stored session are not published", [xm6.address in h.published.batteryHistory, buds.address in h.published.batteryHistory], [false, false]);
            tally.check("the first level opens a discharge", watch._trackers[xm6.address]?.open?.from, 50);
            xm6.battery = 0.4;
        }, () => {
            xm6.battery = 0.3;
        }, () => {
            tally.check("nothing is stored while it drains", store.recorded.length, 0);
            xm6.connected = false;
        }, () => {
            const s = store.recorded[0]?.[1];
            tally.check("a disconnect stores the discharge", [store.recorded.length, store.recorded[0]?.[0], s?.from, s?.to, s?.end > s?.start], [1, xm6.address, 50, 30, true]);
            tally.check("and publishes the device with its week", [h.published.batteryHistory?.[xm6.address]?.name, h.published.batteryHistory?.[xm6.address]?.week.length], ["WH-1000XM6", 1]);
            tally.check("the earbuds without a level store nothing", [store.recorded.some(r => r[0] === buds.address), buds.address in watch._trackers], [false, false]);
            // Back, then put on its charger
            xm6.connected = true;
        }, () => {
            xm6.battery = 0.2;
        }, () => {
            log.setPower(xm6.address, {
                "state": 1
            });
            xm6.battery = 0.25;
        }, () => {
            tally.check("a charge stores the discharge before it", [store.recorded.length, store.recorded[1]?.[1]?.from, store.recorded[1]?.[1]?.to], [2, 30, 20]);
            tally.check("no discharge is open while charging", watch._trackers[xm6.address]?.open, null);
            log.setPower(xm6.address, null);
            xm6.battery = 0.16;
        }, () => {
            tally.check("above the threshold: no warning", h.warned, []);
            xm6.battery = 0.15;
        }, () => {
            tally.check("at the threshold: one warning", h.warned, [[xm6.address, 15]]);
            xm6.battery = 0.14;
        }, () => {
            xm6.battery = 0.16;
        }, () => {
            xm6.battery = 0.13;
        }, () => {
            tally.check("once per discharge, however it jitters", h.warned.length, 1);
            // Charged, then drained again under Do not disturb
            xm6.battery = 0.9;
        }, () => {
            watch.dnd = true;
            xm6.battery = 0.1;
        }, () => {
            tally.check("Do not disturb holds the warning", h.warned.length, 1);
            watch.dnd = false;
        }, () => {
            tally.check("and it comes when Do not disturb ends", h.warned, [[xm6.address, 15], [xm6.address, 10]]);
            watch.dnd = true;
            watch.dnd = false;
        }, () => {
            tally.check("only once", h.warned.length, 2);
            watch.threshold = 0;
            xm6.battery = 0.9;
        }, () => {
            xm6.battery = 0.05;
        }, () => {
            tally.check("off never warns", h.warned.length, 2);
        }]
    property int i: 0
    // A step that throws is a failure, not a test that never ends
    Timer {
        interval: 50
        repeat: true
        running: true
        onTriggered: {
            try {
                h.steps[h.i++]();
            } catch (e) {
                tally.check("step " + (h.i - 1) + " runs", String(e), "");
            }
            if (h.i >= h.steps.length) {
                stop();
                tally.finish();
            }
        }
    }
}
