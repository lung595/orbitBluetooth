import QtQuick
import "components/common"

// Test of "Turn Bluetooth off when unused" (AutoOff, in the daemon): the
// countdown runs only while Bluetooth is on with nothing connected and no
// scan or pairing, starts from zero each time that becomes true, turns the
// adapter off once when it ends, and never turns it on. A "minute" lasts
// 300 ms here; one step every 100 ms. Run with tests/qml/run.sh.
Item {
    id: h

    property var calls: []

    AutoOff {
        id: off
        active: true
        minutes: 1
        minuteMs: 300
        bluetoothOn: true
        connected: false
        busy: false
        turnOff: () => {
            h.calls.push("off");
            off.bluetoothOn = false;
        }
    }

    Tally {
        id: tally
    }

    readonly property var wait2: [() => {}, () => {}]

    property var steps: [() => {
            tally.check("on, nothing connected: counting from the start", off.counting, true);
            off.connected = true;
            tally.check("a device connects: cancelled", off.counting, false);
        }, ...wait2, () => {
            off.connected = false;
            tally.check("back to nothing connected: counting again", off.counting, true);
        }, () => {
            off.busy = true;
            tally.check("a scan or a pairing: held back", off.counting, false);
        }, ...wait2, ...wait2, () => {
            tally.check("nothing turned off during the scan", h.calls, []);
            off.busy = false;
        }, () => {
            tally.check("200 ms after the scan: not yet (it starts from zero)", h.calls, []);
        }, ...wait2, () => {
            tally.check("the delay ended: turned off once", h.calls, ["off"]);
            tally.check("off: nothing counts", off.counting, false);
        }, ...wait2, ...wait2, () => {
            tally.check("Orbit never turns it back on", off.bluetoothOn, false);
            off.bluetoothOn = true;
            tally.check("the user turns it on: a fresh countdown", off.counting, true);
            off.active = false;
            tally.check("option off: cancelled", off.counting, false);
        }, ...wait2, ...wait2, () => {
            tally.check("option off: never turned off", h.calls, ["off"]);
            off.active = true;
            off.minutes = 2;
        }, ...wait2, ...wait2, () => {
            tally.check("2 minutes (600 ms): not yet after 400 ms", h.calls, ["off"]);
        }, ...wait2, ...wait2, () => {
            tally.check("2 minutes: turned off", h.calls, ["off", "off"]);
        }]
    property int i: 0
    // A step that throws is a failure, not a test that never ends
    Timer {
        interval: 100
        repeat: true
        running: true
        onTriggered: {
            try {
                h.steps[h.i++]();
            } catch (e) {
                tally.failures++;
                print("FAIL step " + h.i + " threw: " + e);
            }
            if (h.i >= h.steps.length)
                tally.finish();
        }
    }
}
