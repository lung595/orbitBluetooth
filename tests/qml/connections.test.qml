import QtQuick
import qs.Services
import "components/scene"

// Test of OrbitConnections' keyboard-profile question (P115): a "headset"
// that can also type is held back with a toast and no other note; dragging
// it in again within the minute unblocks and connects it; letting the minute
// pass forgets it. One step every 300 ms. Run with tests/qml/run.sh.
Item {
    id: h

    Component {
        id: dev
        Device {}
    }

    // The scene, reduced to what the connection flow calls
    QtObject {
        id: scene
        property var notes: []
        property var played: []
        readonly property var ancService: null
        readonly property var sounds: ({
                "play": name => scene.played = scene.played.concat([name])
            })
        function wake() {
        }
        function explain(text) {
            notes = notes.concat([text]);
        }
        function emitWave(on) {
        }
    }

    // One planet, its device swapped in by each step
    Repeater {
        id: bodies
        model: 1
        delegate: Item {
            property var device: null
            readonly property string address: device ? device.address : ""
            readonly property bool connected: device ? device.connected : false
            property string phase: "idle"
            property real cancelledAt: 0
            property real connectStartedAt: 0
            property real disconnectStartedAt: 0
            property int shakes: 0
            function shake() {
                shakes++;
            }
            function release() {
            }
            function celebrate() {
            }
        }
    }

    OrbitConnections {
        id: connections
        scene: scene
        bodies: bodies
    }

    // The one-minute wait is private to the flow: the test finds it to
    // check it runs and to end it early instead of waiting 60 s
    function confirmWait() {
        return connections.resources.find(o => o.interval === 60000);
    }

    Tally {
        id: tally
    }
    // A new headset that also exposes the classic keyboard profile
    function typingHeadset(name) {
        const b = bodies.itemAt(0);
        b.device = dev.createObject(h, {
            "address": "00:00:00:00:00:01",
            "name": name,
            "deviceName": name,
            "icon": "audio-headset",
            "uuids": ["0000110b-0000-1000-8000-00805f9b34fb", "00001124-0000-1000-8000-00805f9b34fb"]
        });
        b.phase = "idle";
        return b;
    }

    property var b: null
    property var steps: [() => {
            h.b = typingHeadset("Jabra Elite");
            connections.startConnect(h.b);
            tally.check("first drag pairs", h.b.phase, "connecting");
        }, () => {
            tally.check("held for the user's answer", connections._confirm, h.b.device);
            tally.check("still blocked", h.b.device.blocked, true);
            tally.check("the toast says why, with the guide", ToastService.log, ["pairing-safety"]);
            tally.check("no second note on top of the toast", scene.notes, []);
            tally.check("back out of the belt", [h.b.phase, h.b.shakes, scene.played], ["idle", 1, ["error"]]);
            tally.check("the one-minute wait runs", confirmWait().running, true);
            tally.check("not connected yet", BluetoothService.log.slice(-1), ["pair Jabra Elite"]);
            connections.startConnect(h.b);
        }, () => {
            tally.check("second drag: unblocked", h.b.device.blocked, false);
            tally.check("second drag: question closed", [connections._confirm, confirmWait().running], [null, false]);
            tally.check("second drag: connects", BluetoothService.log.slice(-1), ["connect Jabra Elite"]);
            tally.check("second drag: kept", h.b.device.forgotten, false);
            h.b = typingHeadset("Jabra Evolve");
            connections.startConnect(h.b);
        }, () => {
            tally.check("asked again for a new one", connections._confirm, h.b.device);
            confirmWait().triggered();
            tally.check("no answer within the minute: forgotten", [h.b.device.forgotten, h.b.device.trusted, h.b.device.blocked], [true, false, false]);
            tally.check("no answer: question closed", connections._confirm, null);
        }, () => {
            tally.finish();
        }]
    property int i: 0
    Timer {
        interval: 300
        repeat: true
        running: true
        onTriggered: h.steps[h.i++]()
    }
}
