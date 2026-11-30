import QtQuick
import "components/common"

// Test of Notifier: what is told and what is not. A connection change is
// told once the link settles, never for the devices found at start, a
// flapping link, a hidden device, Do not disturb, the popups turned off or
// Bluetooth turned off; the low-battery warning skips hidden devices only.
// A stand-in records the commands instead of running `dms notify`, so the
// test sends no real notification. Run with tests/qml/run.sh.
Item {
    id: h

    property var sent: []

    // The few Prefs the notifier reads
    QtObject {
        id: prefs
        property bool notifyConnections: true
        property var hidden: []
        property var glyphOverrides: ({})
        function isHidden(address) {
            return hidden.includes(address);
        }
    }
    Notifier {
        id: notifier
        prefs: prefs
        send: argv => h.sent = h.sent.concat([argv])
    }

    Device {
        id: xm6
        address: "AA:00:00:00:00:01"
        name: "WH-1000XM6"
    }
    Device {
        id: mouse
        address: "AA:00:00:00:00:02"
        name: "-rf <b>Mouse</b>"
        icon: "input-mouse"
    }

    Tally {
        id: tally
    }

    // Each step returns how long to wait before the next one (100 ms if not)
    property var steps: [() => {
            notifier.linked(xm6, true, true);
            notifier.linked(mouse, true, false);
        }, () => {
            tally.check("nothing for the devices found at start", [h.sent, Object.keys(notifier._pending)], [[], []]);
            notifier._born = 0;
            notifier.linked(xm6, false, false);
        }, () => {
            tally.check("nothing until the link settles", h.sent, []);
            return 2200;
        }, () => {
            tally.check("then one silent, transient popup", h.sent, [["dms", "notify", "-a", "Orbit", "-i", "material:headphones", "-h", "boolean:suppress-sound:true", "-e", "--", "WH-1000XM6", "Disconnected"]]);
            h.sent = [];
            // A flapping link ends where it started: nothing to tell
            notifier.linked(xm6, true, false);
            notifier.linked(xm6, false, false);
            notifier._flush();
            tally.check("a flap that ends as it began says nothing", h.sent, []);
            notifier.linked(xm6, true, false);
            notifier.linked(xm6, false, false);
            notifier.linked(xm6, true, false);
            notifier._flush();
            tally.check("a flap that ends elsewhere is told once", h.sent.map(a => a[a.length - 1]), ["Connected"]);
            h.sent = [];
            notifier.linked(mouse, false, false);
            notifier._flush();
            tally.check("a name is a title, never a flag or markup", h.sent[0]?.slice(5), ["material:mouse", "-h", "boolean:suppress-sound:true", "-e", "--", "-rf ‹b›Mouse‹/b›", "Disconnected"]);
            h.sent = [];
            prefs.hidden = [xm6.address];
            notifier.linked(xm6, false, false);
            notifier._flush();
            tally.check("a hidden device says nothing", h.sent, []);
            prefs.hidden = [];
            notifier.dnd = true;
            notifier.linked(xm6, true, false);
            notifier._flush();
            tally.check("Do not disturb says nothing", h.sent, []);
            notifier.dnd = false;
            prefs.notifyConnections = false;
            notifier.linked(xm6, false, false);
            notifier._flush();
            tally.check("popups turned off say nothing", h.sent, []);
            prefs.notifyConnections = true;
            notifier.linked(xm6, true, false);
            notifier.adapterOn = false;
            notifier.linked(xm6, false, false);
            notifier.linked(mouse, true, false);
            notifier._flush();
            tally.check("Bluetooth turned off: no wave of disconnects", h.sent.map(a => a[a.length - 2] + " " + a[a.length - 1]), ["-rf ‹b›Mouse‹/b› Connected"]);
            h.sent = [];
            notifier.lowBattery(xm6, 15);
            tally.check("the low-battery warning stays in the center", h.sent, [["dms", "notify", "-a", "Orbit", "-i", "material:battery_alert", "-h", "boolean:suppress-sound:true", "--", "WH-1000XM6", "Battery low: 15 % left"]]);
            prefs.hidden = [xm6.address];
            notifier.lowBattery(xm6, 10);
            tally.check("but not for a hidden device", h.sent.length, 1);
        }]
    property int i: 0
    // A step that throws is a failure, not a test that never ends
    Timer {
        interval: 100
        repeat: true
        running: true
        onTriggered: {
            let wait = 0;
            try {
                wait = h.steps[h.i++]() || 0;
            } catch (e) {
                tally.check("step " + (h.i - 1) + " runs", String(e), "");
            }
            if (h.i >= h.steps.length) {
                stop();
                tally.finish();
            }
            interval = wait || 100;
        }
    }
}
