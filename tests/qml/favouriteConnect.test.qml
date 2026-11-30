import QtQuick
import "components/common"

// Test of the star's auto-connect (FavouriteConnect, in the daemon): Orbit asks
// BlueZ to connect each favourite once per Bluetooth-on period, after a 2 s
// settle, and a favourite that shows up later in the period once too; never a
// device it was not asked about, never twice, never one already connected, so
// a disconnection by the user is never undone. The devices are stand-ins and
// the connect only writes a log. One step every 100 ms. Run with tests/qml/run.sh.
Item {
    id: h

    readonly property string a: "AA:BB:CC:DD:EE:01"
    readonly property string b: "AA:BB:CC:DD:EE:02"
    readonly property string c: "AA:BB:CC:DD:EE:03"
    readonly property string e: "AA:BB:CC:DD:EE:05"

    Device {
        id: devA
        address: h.a
        name: "A"
        paired: true
    }
    Device {
        id: devB
        address: h.b
        name: "B"
        paired: true
    }
    Device {
        id: devC
        address: h.c
        name: "C"
        paired: true
        connected: true
    }
    Device {
        id: devD
        address: "AA:BB:CC:DD:EE:04"
        name: "D"
    }
    Device {
        id: devE
        address: h.e
        name: "E"
        paired: true
    }

    property var asked: []
    property var askedAtStart: []

    FavouriteConnect {
        id: fav
        bluetoothOn: false
        devices: [devA, devB, devC]
        favourites: ({
                [h.a]: true,
                [h.c]: true,
                [h.e]: true
            })
        connectDevice: d => h.asked.push(d.name)
    }
    // The shell starts with Bluetooth on
    FavouriteConnect {
        bluetoothOn: true
        devices: [devB]
        favourites: ({
                [h.b]: true
            })
        connectDevice: d => h.askedAtStart.push(d.name)
    }

    Tally {
        id: tally
    }

    // 2 s and a bit: the settle after power-on
    readonly property var settle: Array(21).fill(() => {})

    property var steps: [() => {
            tally.check("Bluetooth off: nothing asked", h.asked, []);
            fav.bluetoothOn = true;
            tally.check("on: nothing at once, BlueZ settles first", h.asked, []);
        }, ...settle, () => {
            tally.check("after the settle: the idle favourite only (B is not starred, C is connected)", h.asked, ["A"]);
            tally.check("shell started with Bluetooth on: its favourite asked too", h.askedAtStart, ["B"]);
            // The user disconnects C; another device turns up
            devC.connected = false;
            fav.devices = [devA, devB, devC, devD];
            tally.check("a disconnection is never undone, a new device not starred is left", h.asked, ["A"]);
            // A favourite shows up in the period
            fav.devices = [devA, devB, devC, devD, devE];
            tally.check("a favourite that shows up: asked at once", h.asked, ["A", "E"]);
            fav.devices = [devA, devB, devC, devE];
            tally.check("A's try failed: no retry in the same period", h.asked, ["A", "E"]);
            // Off during the settle: nothing
            fav.bluetoothOn = false;
            fav.bluetoothOn = true;
            fav.bluetoothOn = false;
        }, ...settle, () => {
            tally.check("off again before the settle ended: nothing asked", h.asked, ["A", "E"]);
            fav.bluetoothOn = true;
        }, ...settle, () => {
            tally.check("a new on-period: each idle favourite once more", h.asked, ["A", "E", "A", "C", "E"]);
            fav.favourites = ({});
            fav.bluetoothOn = false;
            fav.bluetoothOn = true;
        }, ...settle, () => {
            tally.check("unstarred: never asked", h.asked.length, 5);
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
