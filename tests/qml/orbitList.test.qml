import QtQuick
import QtTest
import qs.Services
import "components/scene"

// Test of the narrow scene's list (OrbitList, under 260 px wide): the orbit
// is hidden and frozen, the rows are the orbit's devices (connected first),
// and a row's button runs the orbit's own connect and disconnect. Wider, the
// orbit is back. Run with tests/qml/run.sh.
Item {
    id: h
    width: 250
    height: 400

    Device {
        id: cans
        address: "AA:00:00:00:00:01"
        name: "Cans"
        icon: "audio-headphones"
        paired: true
        connected: true
        battery: 0.72
    }
    Device {
        id: mouseDevice
        address: "AA:00:00:00:00:02"
        name: "Mouse"
        icon: "input-mouse"
        paired: true
        signalStrength: 60
    }
    Device {
        id: pad
        address: "AA:00:00:00:00:03"
        name: "Pad"
        icon: "input-gaming"
        paired: true
        connected: true
        battery: 0.4
    }

    OrbitScene {
        id: scene
        anchors.fill: parent
        active: true
        autoScan: false
        previewDevices: [mouseDevice, cans, pad]
    }

    // Only here for its mouse events: left to run (`when` true) it would find no test
    // function, finish and quit the whole test before the steps
    TestCase {
        id: mouse
        name: "orbitList"
        when: false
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
    function list() {
        return all(scene, c => c.rows !== undefined && c.night !== undefined)[0] ?? null;
    }
    function row(name) {
        return all(list(), c => c.busy !== undefined && c.body !== undefined).find(r => r.body.name === name);
    }
    function button(name) {
        return all(row(name), c => c.hoverEnabled !== undefined && c.cursorShape !== undefined)[0];
    }
    function word(name) {
        return all(row(name), c => ["Connect", "Disconnect", "Cancel"].includes(c.text))[0].text;
    }
    function press(name) {
        const b = button(name), p = b.mapToItem(scene, b.width / 2, b.height / 2);
        mouse.mouseClick(scene, p.x, p.y, Qt.LeftButton);
    }
    function ranks() {
        return list().rows.map(b => b.connected ? 0 : b.paired ? 1 : 2);
    }

    readonly property var steps: [
        () => {
            tally.check("narrow: the list, the orbit hidden and frozen", [scene.listMode, !!list(), scene.world.visible, scene.awake], [true, true, false, false]);
            tally.check("one row per device, connected first", [list().rows.map(b => b.name).sort(), ranks()], [["Cans", "Mouse", "Pad"], [0, 0, 1]]);
            tally.check("each says what its button does", ["Cans", "Mouse"].map(word), ["Disconnect", "Connect"]);
            press("Mouse");
        },
        () => {
            tally.check("Connect runs the orbit's connect", [BluetoothService.log.includes("connect Mouse"), mouseDevice.connected], [true, true]);
            tally.check("once connected it moves up and offers to disconnect", [ranks(), word("Mouse")], [[0, 0, 0], "Disconnect"]);
            press("Cans");
            tally.check("Disconnect runs the orbit's disconnect", cans.disconnects, 1);
        },
        () => {
            row("Cans").body.phase = "connecting";
            scene.wake();
            // Long enough for the bodies to settle behind the list
            return 3000;
        },
        () => {
            h.fx0 = scene.fxTime;
        },
        () => {
            tally.check("a pending connect offers Cancel and draws no comet behind the list", [word("Cans"), scene.settled, scene.fxTime], ["Cancel", true, h.fx0]);
            row("Cans").body.phase = "idle";
        },
        () => {
            h.width = 320;
        },
        () => {
            tally.check("wide enough: the orbit is back", [scene.listMode, !!list(), scene.world.visible, scene.awake], [false, false, true, true]);
        }
    ]
    property real fx0: 0
    property int at: 0
    Timer {
        id: clock
        interval: 400
        onTriggered: h.next()
    }
    function next() {
        if (at >= steps.length) {
            tally.finish();
            return;
        }
        // A step may return how long to wait before the next one
        clock.interval = steps[at++]() || 400;
        clock.start();
    }
    Component.onCompleted: clock.start()
}
