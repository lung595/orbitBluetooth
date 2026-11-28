import QtQuick
import qs.Services
import "components/scene"

// Test that each pending connect and disconnect gets its own deadline. The
// flow had one timer per kind, restarted by every request: a connect started
// 20 s after another gave the first one 45 s instead of 25, and a second pull
// took the first one's disconnect watch away. The deadlines are shortened
// here (1 s, the second request 0.6 s after the first) instead of waiting
// 25 s. Run with tests/qml/run.sh.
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
        readonly property var ancService: null
        readonly property var sounds: ({
                "play": name => {}
            })
        function wake() {
        }
        function explain(text) {
            notes = notes.concat([text]);
        }
        function emitWave(on) {
        }
    }

    Repeater {
        id: bodies
        model: 2
        delegate: Item {
            property var device: null
            readonly property string address: device ? device.address : ""
            // Set by the test: the stub service lands every connect, these never do
            property bool connected: false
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

    // The two watches are private to the flow: found by their usual deadline
    function watch(ms) {
        return connections.resources.find(o => o.timeout === ms);
    }

    Tally {
        id: tally
    }
    // A paired headset (connected or not), on body i
    function headset(i, connected) {
        const b = bodies.itemAt(i);
        b.device = dev.createObject(h, {
            "address": "00:00:00:00:00:0" + i,
            "name": "Headset " + i,
            "paired": true,
            "connected": connected,
            "lingers": true
        });
        b.connected = connected;
        b.phase = "idle";
        b.shakes = 0;
        return b;
    }
    function phases() {
        return [bodies.itemAt(0).phase, bodies.itemAt(1).phase];
    }

    property var pending: null
    property var stuck: null
    property var steps: [() => {
            h.pending = watch(25000);
            h.stuck = watch(8000);
            tally.check("both watches found", [!!h.pending, !!h.stuck], [true, true]);
            h.pending.timeout = 1000;
            h.stuck.timeout = 1000;
            connections.startConnect(headset(0, false));
            tally.check("nothing runs but the first connect's watch", [h.pending.running, h.stuck.running], [true, false]);
        }, () => {
            connections.startConnect(headset(1, false));
        }, () => {
            // 1.2 s: the first is past its 1 s, the second is at 0.6 s
            tally.check("the first connect fails on time, the second still waits", phases(), ["idle", "connecting"]);
            tally.check("its wait goes on", h.pending.running, true);
        }, () => {
            tally.check("the second fails 1 s after its own start", phases(), ["idle", "idle"]);
            tally.check("two connect notes, then the watch stops", [scene.notes.length, h.pending.running], [2, false]);
            connections.startDisconnect(headset(0, true));
        }, () => {
            connections.startDisconnect(headset(1, true));
        }, () => {
            tally.check("the first pull comes back on time, the second still waits", phases(), ["idle", "disconnecting"]);
            tally.check("the first one shakes", bodies.itemAt(0).shakes, 1);
        }, () => {
            tally.check("the second pull comes back 1 s after its own start", phases(), ["idle", "idle"]);
            tally.check("two stuck notes, then the watch stops", [scene.notes.length, h.stuck.running], [4, false]);
            tally.finish();
        }]
    property int i: 0
    Timer {
        interval: 600
        repeat: true
        running: true
        onTriggered: h.steps[h.i++]()
    }
}
